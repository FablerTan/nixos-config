#!/usr/bin/env bash
# ---------------------------------------------------------------
# 在 Arch 宿主机上启动这台 NixOS VM。
#
# 为什么不能直接跑 ./result/bin/run-nixvm-vm：
#   QEMU 是 Nix 编译的，它的 libglvnd 会去 /run/opengl-driver 找显卡驱动
#   —— 那是 NixOS 的路径，Arch 上没有。结果 eglGetDisplay 返回空，
#   QEMU 在 libepoxy 里直接断言崩溃（gtk 和 sdl 后端都会）。
#
#   两个环境变量把这条路补上：
#     LD_LIBRARY_PATH                     让 nix 的 ld.so 找得到 /usr/lib 下的 libEGL_nvidia
#     __EGL_VENDOR_LIBRARY_FILENAMES      直接告诉 libglvnd 宿主的驱动清单在哪
#
#   这两个变量只在 Arch 上需要。等系统换成 NixOS 之后，直接跑
#   ./result/bin/run-nixvm-vm 就行。
#
# 另外两件事：
#   SHARED_DIR   客户机的 /tmp/shared 指向它（宿主目录），默认 ./vm-shared。
#                往里面放文件客户机就能看到，客户机写出来的文件宿主机也能看到。
#   -serial      客户机的 ttyS0 接到 ./vm-serial.sock（unix socket）。
#                用 `socat -,raw,echo=0 UNIX-CONNECT:vm-serial.sock` 或任意
#                能连 unix socket 的工具接上去，就是一个真正的串口控制台。
#                客户机 kernel 参数里已经有 console=ttyS0，systemd 会自动
#                在 ttyS0 上起 agetty，所以连上就是登录提示。
# ---------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

mkdir -p vm-shared
rm -f vm-serial.sock

exec env \
  LD_LIBRARY_PATH=/usr/lib \
  __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
  SHARED_DIR="$PWD/vm-shared" \
  ./result/bin/run-nixvm-vm \
  -serial "unix:$PWD/vm-serial.sock,server=on,wait=off" \
  "$@"
