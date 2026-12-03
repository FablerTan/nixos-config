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
#     LD_LIBRARY_PATH                       让 nix 的 ld.so 找得到 /usr/lib 下的 libEGL_nvidia
#     __EGL_VENDOR_LIBRARY_FILENAMES        直接告诉 libglvnd 宿主的驱动清单在哪
#
# 这两个变量只在 Arch 上需要。等系统换成 NixOS 之后，直接跑
# ./result/bin/run-nixvm-vm 就行。
# ---------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

exec env \
  LD_LIBRARY_PATH=/usr/lib \
  __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
  ./result/bin/run-nixvm-vm "$@"
