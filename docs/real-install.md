# 真机安装：把这块盘整块换成 NixOS

目标机器 `fabler`：i7-14700KF / RTX 4070 / 954 GB NVMe（`/dev/nvme0n1`）。
目前跑 Arch，**整盘替换，不保留**。整个过程约 40 分钟，其中一半在等下载。

装机当天这台机器已经没系统了，**用手机或另一台设备打开这个文件的在线版照着做**：
<https://github.com/FablerTan/nixos-config/blob/main/docs/real-install.md>

先说清楚一件事：**唯一不可逆的是第 4 步分区**，在那之前每一步都能反悔。

---

## 1. 在 Arch 上准备

```bash
cd ~/workspace/nixos-config
git push          # 仓库必须在 GitHub 上，live ISO 里要靠它拉配置
```

下载官方 ISO（26.11 或更新，建议 graphical 版，自带 `git`、`nmtui`、`parted`）：

```bash
sudo dd if=nixos-graphical-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

> `of=` 写错就是抹掉一块盘。先 `lsblk` 确认 U 盘的名字，别凭记忆。

顺带确认 Secure Boot：这台机器现在是**关着的**（值 0），不用动。

```bash
od -An -t u1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c | awk '{print $NF}'
# 0 = 关（这台就是）；1 = 开 → 装之前必须进 BIOS 关掉，
# 否则 live ISO 是未签名内核，根本起不来
```

## 2. 从 U 盘启动

开机按 F12/F11 选 U 盘，**只走 UEFI**（CSM/Legacy 关掉）。

## 3. 联网

```bash
nmtui                    # 有 WiFi 就选 WiFi，插网线就不用管
ping -c1 nixos.org
```

后面 `nixos-install` 要下载 1 GB 以上，没网走不下去。

### 3.1 网络要走代理怎么办

先分清两件事：**GitHub 基本是硬门槛**——flake 的 nixpkgs 输入是 `github:NixOS/nixpkgs`，开机时要现场从 github.com 拉 tarball，国内直连经常断；`cache.nixos.org` 一般连得上（Cloudflare），只是慢。所以「靠国内镜像绕开代理」这条路走不通，装机时最好有一个能用的代理。

**方式一：旁路由做透明代理（本次走这条）**

思路一句话：把本机的**默认网关和 DNS 都指向旁路由**，剩下的它自己按规则分流；nix 完全不需要环境变量，`cache.nixos.org` 和 github 都当普通流量处理。

先查清三件事：

```bash
ip -4 a                    # 本机地址/网段：192.168.31.0/24
ip route | grep default    # 现在的默认网关（主路由）
ip neigh                   # 邻居表，旁路由通常在这里能看见
```

本机网络：主路由 `192.168.31.1`，**Clash 旁路由 `192.168.31.122`**（下面的命令已按这个填好，不用再改）。

DNS 用 NetworkManager 改，**不要手改 `/etc/resolv.conf`**——那是 NM 生成的文件，随时会被覆盖：

```bash
nmcli -t -f NAME con show --active        # 拿连接名，例如 "Wired connection 1"
sudo nmcli con mod "<连接名>" ipv4.dns 192.168.31.122 ipv4.ignore-auto-dns yes
sudo nmcli con up "<连接名>"
```

网关这一句只能手工加（DHCP 模式下 NetworkManager 不允许指定网关，`ipv4.gateway` 只对静态地址生效）：

```bash
sudo ip route replace default via 192.168.31.122
```

然后**三条都通才能往下走**：

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://github.com
curl -sS -o /dev/null -w '%{http_code}\n' https://cache.nixos.org/nix-cache-info
git ls-remote https://github.com/NixOS/nixpkgs HEAD >/dev/null && echo GIT-OK
```

前两条要出 `200`。第三条是重点：它模拟的正是 flake 拉输入的动作，只 ping 通不算数。

> 这套是临时的：网卡重连或重启就回主路由，撑过装机那 30 分钟足够了。想固化成静态地址，用 `nmtui` 填一个 **DHCP 池之外**的 IP（池是 `.100–.199` 就挑 `.240`），网关和 DNS 都填旁路由。

**方式二：只有 HTTP/SOCKS 端口，没有透明代理**

这种情况下只在 shell 里 `export` 是不够的。**nix 的下载是 `nix-daemon` 那个进程干的，它不继承你 shell 的环境变量**，典型症状是「flake 求值通了，一开始下载就卡死」。得单独给守护进程设一份：

```bash
export http_proxy=http://192.168.31.122:7890
export https_proxy=$http_proxy
export all_proxy=socks5://192.168.31.122:7890    # 可选

sudo systemctl set-environment http_proxy=$http_proxy https_proxy=$http_proxy
sudo systemctl restart nix-daemon
sudo systemctl show-environment | grep -i proxy  # 确认守护进程那边也拿到了

git config --global http.proxy $http_proxy        # 让 git clone 也走代理
```

之后用 `sudo` 跑的命令要带 `-E`（`sudo -E nixos-install ...`），否则 sudo 会把环境变量清掉。

**装完之后**：新系统第一次开机，NetworkManager 会重新从主路由 `192.168.31.1` 拿 DHCP，代理就没了。进桌面后跑一遍同样的三句（连接名可能是 `Wired connection 1` 或你的 WiFi SSID）：

```bash
nmcli -t -f NAME con show --active
sudo nmcli con mod "<连接名>" ipv4.dns 192.168.31.122 ipv4.ignore-auto-dns yes
sudo nmcli con up "<连接名>"
sudo ip route replace default via 192.168.31.122
```

这条命令是临时的，重启会丢。想固化就 `nmtui` 填静态地址：IP 挑 DHCP 池之外的（比如 `192.168.31.240/24`），网关和 DNS 都填 `192.168.31.122`。这是一次性的网络设置，不进 flake。

日常 `nixos-rebuild` 想更快，可以在配置里加国内镜像的 `nix.settings.substituters`（USTC / 交大等都有 `cache.nixos.org` 的镜像），那是优化项，等系统跑起来再加。

## 4. 分区（唯一不可逆的一步）

```bash
lsblk                    # 先看清：nvme0n1 是不是那块 954G 的盘
```

新布局：**ESP 2G + swap 8G + 剩下的全给根**。

```bash
sudo sgdisk --zap-all /dev/nvme0n1

sudo sgdisk \
  --new=1:0:+2G   --typecode=1:ef00 --change-name=1:ESP \
  --new=2:0:+8G   --typecode=2:8200 --change-name=2:swap \
  --new=3:0:0     --typecode=3:8300 --change-name=3:nixos \
  /dev/nvme0n1
```

为什么这么切：

| 分区 | 大小 | 理由 |
|---|---|---|
| ESP | 2G | systemd-boot 每个 generation 占一份 kernel+initrd，配置里锁了 `configurationLimit = 10`；原来的 1G 会被 10 代 × 约 100 MB 塞满，满到一定程度就再也引导不了 |
| swap | 8G | 31 GB 内存平时用不上，但完全没有 swap 时内存见底会直接 OOM kill；8G 是便宜的缓冲。想换 zram 是纯配置改动，装进 NixOS 之后再做 |
| 根 | 剩余 | 家目录和系统同一分区，简化。以后想要快照再上 btrfs 也不迟 |

## 5. 格式化 + 挂载

```bash
sudo mkfs.fat -F 32 -n ESP   /dev/nvme0n1p1
sudo mkswap      -L swap     /dev/nvme0n1p2
sudo mkfs.ext4   -L nixos    /dev/nvme0n1p3

sudo mount /dev/disk/by-label/nixos /mnt
sudo mkdir -p /mnt/boot
sudo mount /dev/disk/by-label/ESP /mnt/boot
sudo swapon /dev/disk/by-label/swap
```

用 label 而不是 `/dev/nvme0n1p3`，是为了后面 `hardware-configuration.nix` 里拿到的是 UUID，盘序变了也不会挂错。

## 6. 生成硬件文件

```bash
sudo nixos-generate-config --root /mnt
```

它探测出真实的分区 UUID、CPU 微码、内核模块，写到 `/mnt/etc/nixos/hardware-configuration.nix`。
**这是整个仓库唯一依赖具体硬件的东西**，其余模块换台机器照样能用。

## 7. 把仓库拉下来，换上真的硬件文件

```bash
git clone https://github.com/FablerTan/nixos-config.git ~/nixos-config
cp /mnt/etc/nixos/hardware-configuration.nix ~/nixos-config/hosts/fabler/hardware-configuration.nix
cd ~/nixos-config && git add -A && git status
```

没网就用 U 盘把仓库拷过来（`git clone` 换成从 U 盘 `cp -r` 即可）。

> 坑：flake 只认 **git 已追踪**的文件。`hardware-configuration.nix` 是覆盖已追踪文件，改完立刻可见；但凡是新建的文件，一定要 `git add`，否则 nix 会报 `path does not exist` 而 `ls` 明明看得见。

## 8. 安装

```bash
sudo nixos-install --root /mnt --flake .#fabler \
  --option experimental-features "nix-command flakes"
```

- 会下载约 1 GB 替身包，另有几十个包（NVIDIA 驱动、niri、ghostty、火狐……）现场构建，10–30 分钟看网速
- 中途提示设置 **root 密码**：随便设一个，之后日常用不到（`sudo.wheelNeedsPassword = false`，wheel 组免密 sudo）
- 结尾出现 `installation finished!` 就成功了

## 9. 第一次开机

```bash
sudo reboot      # 记得拔 U 盘
```

- systemd-boot 菜单选第一项 `NixOS`
- GDM 登录：用户 `fabler`，密码 `nixos`（配置里的 `initialPassword`，只在装机时生效一次）
- **进桌面第一件事**：开终端 `passwd` 改掉密码

桌面没起来的话：`Ctrl+Alt+F2` 切 tty，用 fabler/nixos 登录，`journalctl -b -1 -p err` 看上一次启动的错误。
这条路和 VM 里走串口是同一个思路：图形层挂了，文本层照样能查。

## 10. 装完逐条验

- [ ] `niri msg outputs` → 显示器在，分辨率对
- [ ] `Mod+T` 出 ghostty（真机终端是 ghostty，VM 里是 foot）
- [ ] `Mod+D` fuzzel 能起图形程序
- [ ] `Mod+B` 火狐能上网
- [ ] `nvidia-smi` 有输出，且桌面没黑屏（`open = true` 的驱动在跑）
- [ ] 声音：`pactl info` 不报错，放首歌听听
- [ ] 蓝牙：`bluetoothctl` 能扫到设备
- [ ] `node -v` = `v24.22.3`；`echo $PATH | tr : '\n' | head -2` 里有 `~/.npm-global/bin`
- [ ] ghostty 里能打出中文（切换键见下）

## 11. 装完之后要补的（不影响能用）

1. **中英切换键**：fcitx5 引擎正常，但 niri 里还没绑切换键。在 `config/niri/config.kdl` 里加一行，再 `nixos-rebuild switch`：
   ```kdl
   Ctrl+Space { spawn-sh "fcitx5-remote -t"; }
   ```
2. **4K 缩放**：DP-3 是 4K，niri 默认 `scale 1`，字会很小。
   ```kdl
   output "DP-3" { scale 1.5; }
   ```
3. **DSH**：`npm i -g @deepseek-ai/dsh` 然后 `dsh web` → http://127.0.0.1:3080
4. **把新生成的 `hardware-configuration.nix` push 回 GitHub**，仓库和机器才算一致；以后改配置只需 `sudo nixos-rebuild switch --flake .#fabler`

## 12. 出错怎么退

| 症状 | 处理 |
|---|---|
| 分区/格式化搞错了 | 还没 `nixos-install` 就重来一遍第 4 步；数据已经没了，但盘还能重装 |
| 装到一半断网 | 直接重跑 `nixos-install`，已下载的包在 `/mnt/nix/store`，不会重下 |
| 卡在 `copying path ...` 不动，或 flake 输入下载超时 | 没连上 github。回 3.1 跑那三条验证；用方式二的话确认 `sudo systemctl show-environment` 里有 `http_proxy`，没有就重新 `set-environment` + 重启 `nix-daemon` |
| 开机进了 GRUB 报错 | ESP 上残留着旧 Arch 的 GRUB 引导项。BIOS 里把 `Linux Boot Manager` 调到第一位；或在 live ISO 里 `efibootmgr -v` 看、`efibootmgr -b 000X -B` 删掉旧项 |
| 卡在启动文字最后一帧 | 和 VM 里那次一样，多半是 niri 配置解析失败。`Ctrl+Alt+F2` 上 tty，`niri validate -c ~/.config/niri/config.kdl` |

## 为什么不用 nixos-anywhere

它是给 **远程、无头** 装机设计的（SSH + kexec 接管目标机），而且自己不负责分区，仍要先分区挂 `/mnt`（或者引入 disko）。
你现在就坐在机器前面、手里是 live ISO，`nixos-install` 一条命令到位，出错能直接看见屏幕上的报错。
等以后有第二台机器要批量装，再上 nixos-anywhere 才划算。

## 附：这台机器的参数

| 项 | 值 |
|---|---|
| 磁盘 | `/dev/nvme0n1` 953.9G（NVMe，唯一一块盘，无 Windows） |
| 原布局 | p1 ESP 1G vfat + p2 swap 4G + p3 ext4 948.9G（/ 与 /home 同分区） |
| 新布局 | p1 ESP 2G + p2 swap 8G + p3 ext4 剩余 |
| CPU | i7-14700KF（无核显，纯独显输出） |
| GPU | RTX 4070（AD104，Ada），`hardware.nvidia.open = true` |
| 内存 | 31 GiB |
| 引导 | UEFI，Secure Boot 关闭 |
| 显示器 | DP-3，4K |
