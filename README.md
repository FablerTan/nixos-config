# fabler 的 NixOS 配置

先在 Arch 上用 Nix 构建一台 VM 看效果，真机等 VM 验过再装。

## 目录

```
flake.nix                     入口：钉住 nixpkgs / home-manager，声明有哪几台机器
modules/
  base.nix                    两机共用：引导、时区、用户、Nix 设置、图形/音频
  desktop.nix                 niri + GDM + 终端/启动器/portal
  input.nix                   fcitx5 + 中文字体
  nvidia.nix                  显卡驱动（只有真机 import）
hosts/
  vm/                         虚拟机：自动登录 + VM 调参
  fabler/                     真机：configurationLimit + NVIDIA
home/
  fabler/default.nix          home-manager：~/.config 里的东西
docs/
  real-install.md             真机安装完整流程（装机时照着做）
.dsh/skills/nixos-config/     agent 用的 NixOS 配置技能（铁律/流程/排障/经验库）
flake.lock                    版本锁，nix 生成，必须提交
```

判断某个配置写在哪，只有三条规则：

1. **换一台机器还成立吗？** 成立就进 `modules/`
2. **是这台机器独有的硬件事实吗？** 是就进 `hosts/<机器>/`
3. **同一份配置文件只差一个值？** 在 `modules/` 里开选项，配置文件写占位符，构建时替换（范例：`options.my.terminal` + niri 配置里的 `@TERMINAL@`）

## 验证（不下载、不构建，几秒出结果）

```bash
nix eval .#nixosConfigurations.vm.config.system.build.toplevel.drvPath
```

这一条能抓出 99% 的配置错误：选项名拼错、类型不对、模块冲突。

## VM

```bash
nix build .#nixosConfigurations.vm.config.system.build.vm
./run-vm.sh
```

`run-vm.sh` 只是给 QEMU 补两个环境变量：Nix 编译的 QEMU 在 Arch 上
找不到显卡驱动（它去 NixOS 的 `/run/opengl-driver` 找），不补就会在
libepoxy 里断言崩溃。换成 NixOS 后可以直接跑
`./result/bin/run-nixvm-vm`。

它还会顺手挂两样东西：

| 挂的东西 | 宿主机 | 客户机 | 用途 |
|---|---|---|---|
| 共享目录 | `./vm-shared/` | `/tmp/shared` | 往客户机里塞脚本；**只读可用**（客户机写不进去） |
| 串口 | `./vm-serial.sock` | `ttyS0` | 一个真正的客户机 shell，不依赖图形界面 |

串口控制台这样连（客户机 kernel 参数里有 `console=ttyS0`，systemd 会自动起 agetty）：

```bash
socat -,raw,echo=0 UNIX-CONNECT:./vm-serial.sock
```

**VM 出问题时的正确排查顺序**：图形界面靠不住就先走串口。图形层挂掉时，
串口登录照样能跑 `journalctl`、`niri msg outputs`、看进程，不用靠截图猜。

第一次会下载几十 GB 的闭包，之后改配置重启只要几秒（包都缓存了）。

进桌面后先确认三件事：GDM 自动登录 → niri 起来 → `Mod+T` 打开 foot。

## 真机

完整流程在 [`docs/real-install.md`](docs/real-install.md)：分区 → 格式化 → 生成硬件文件 → 安装 → 验证清单 → 出错怎么退。装机时照着做，别凭记忆。

一句话版本：U 盘启动 live ISO → `sgdisk` 分区（ESP 2G + swap 8G + 其余全给根）→ 格式化挂到 `/mnt` → `nixos-generate-config --root /mnt` 覆盖掉 `hosts/fabler/hardware-configuration.nix` 里的占位内容 → `nixos-install --root /mnt --flake .#fabler`。**整块盘会被抹掉。**

不用 `nixos-anywhere`：那是远程无头装机的工具，自己也不负责分区；坐在机器前面用 `nixos-install` 步数更少、报错看得见。理由写在文档末尾。

## 十个必踩的坑

1. **flake 只认 git 已追踪的文件。** 新建文件后不 `git add`，nix 会报 `path does not exist`，而 `ls` 明明能看到。
2. **`autoLogin` 只能写进 host 文件。** 它是全局选项，写进 `modules/` 会让真机也免密登录。
3. **NVIDIA 绝不能进 VM 的 import。** VM 没有那块卡，配了会让 niri 黑屏退出。
4. **`/boot` 会满。** ESP 只有 1022M，`configurationLimit = 10` 是保命的，删掉它迟早进不去回滚菜单。
5. **home-manager 激活失败是「静默」的。** 只要 `~/.config` 下有同名文件没人管，激活就报 `would be clobbered` 退出，结果是**所有**用户级配置和包都不落地，而桌面照常进得去。判断方法：`ls ~/.local/state/nix/profiles/` 为空就是没激活成功。已经给 niri 配置加了 `force = true`，并用 `backupFileExtension = "hm-bak"` 兜底。
6. **niri 的默认配置会随版本变，抄旧版会整份失效。** 用到已删除的 action（例如 26.04 不再有 `move-column-to-new-workspace-above`）时，解析失败 → niri 直接退出 → 屏幕停在启动文字的最后一帧。校验办法（宿主机上就能跑，不用开 VM）：

   ```bash
   /nix/store/*-niri-*/bin/niri validate -c config/niri/config.kdl
   ```

   报 `config is valid` 才算过。要拿当前版本的默认配置，最省事的是让 niri 自己生成（删掉配置文件启动一次），再从 `~/.config/niri/config.kdl.hm-bak` 取回。
7. **VM 的 GPU 是 virgl，OpenGL 版本低于 ghostty 要求的 4.3。** ghostty 会 `failed to create EGL context err=error.BadMatch` 启动即崩；而 niri 的 tty 后端明确拒绝软件渲染器（`software EGL renderers are skipped`），所以**不能**用 `MESA_LOADER_DRIVER_OVERRIDE=llvmpipe` 全局兜底——那会让 niri 一个输出都没有。所以终端做成**每台机器的选项**（`options.my.terminal`）：VM 用 foot（CPU 绘制，不挑 GL），真机用 ghostty。niri 配置里写占位符 `@TERMINAL@`，home-manager 构建时用 `replaceStrings` 换成该机器的值——这样只维护一份配置。
8. **fcitx5 有两个独立的坑**（进程和 `GTK_IM_MODULE` 全都正常时也要查这两处）：
   - **引擎不在输入法组里**：只装 addon 不会自动进组，组内只有 `keyboard-us`。判断：`fcitx5-remote -n` 返回 `keyboard-us`。修法：声明 `~/.config/fcitx5/profile`（已由 home-manager 写入，加引擎改 `home/fabler/default.nix`）。
   - **切换键不会自己送达**：`zwp_input_method_v2` 不保证合成器把按键转发给输入法。验证引擎本身：`fcitx5-remote -o`（激活）和 `-t`（切换）能在 `pinyin` / `keyboard-us` 之间切，就说明引擎没问题，缺的只是切换键。要用时在 niri 配置里加一行：`Ctrl+Space { spawn-sh "fcitx5-remote -t"; }`（当前故意没加，因为暂不使用中文输入，加上会占掉全局 `Ctrl+Space`）。
9. **同一个模块里既有 `options` 又有普通配置，必须包在 `config = { ... };` 里。** 顶层出现 `options` 之后，`environment` / `programs` / `services` 这些不能继续平铺，否则报 `unsupported attribute 'environment'`。范例见 `modules/desktop.nix`。

10. **home-manager 的 `home.sessionPath` 在 NixOS 上默认是死配置。** 它只会写进 `/etc/profiles/per-user/<user>/etc/profile.d/hm-session-vars.sh`，而 NixOS 的 `/etc/profile` 只 source 自己的 `set-environment`，**不会** source 这个文件。结果是 `~/.npm-global/bin` 根本不在 `PATH` 里，npm 全局装的东西（`dsh`）一律 `command not found`，图形会话里开的终端同样中招。已在 `modules/base.nix` 用 `environment.extraInit` 补了一行 source（`extraInit` 会拼进 `set-environment`，tty 和图形会话一起生效）。验证：`echo $PATH | tr : '\n' | head -2`，第一行应该是 `/home/fabler/.npm-global/bin`。

## 下一步可以加什么

| 想加的东西 | 落点 |
|---|---|
| ghostty 配置、终端主题 | `home/fabler/default.nix` 的 `xdg.configFile` |
| Steam、gamemode、gamescope | 新建 `modules/gaming.nix`，只在真机 import |
| waybar、主题、字体替换 | 纯用户级配置，不影响系统构建 |
| 密钥管理（agenix） | 等真有需要加密的东西 |
| 分区声明化（disko） | 等第二次装真机 |
