#!/usr/bin/env bash
# Build and install this tree on Kali/Debian (works inside the Kali NetHunter chroot).
# Installs to /usr/local, ahead of a distro aircrack-ng in PATH; the distro package stays.
# Undo: make uninstall (from this directory)
# Env: NO_APT=1 to skip installing build dependencies.
set -euo pipefail
cd "$(dirname "$0")"

if [ "${NO_APT:-0}" != 1 ]; then
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq build-essential autoconf automake libtool \
    pkg-config libnl-3-dev libnl-genl-3-dev libssl-dev zlib1g-dev libpcap-dev libsqlite3-dev \
    libpcre2-dev libhwloc-dev ethtool >/dev/null
fi

autoreconf -i >/dev/null 2>&1
# The distro aircrack-ng ships libaircrack-osdep-1.7.0.so with the same name. On arm64 Debian/Kali
# /usr/lib/aarch64-linux-gnu is searched before /usr/local/lib, so without an rpath the patched
# binaries would load the distro's unpatched library.
./configure -q --with-experimental LDFLAGS="-Wl,-rpath,/usr/local/lib ${LDFLAGS:-}"
grep -q '^#define CONFIG_LIBNL 1' config.h || { echo "ERROR: configured without libnl; install libnl-3-dev libnl-genl-3-dev" >&2; exit 1; }
make -s clean >/dev/null 2>&1 || true
make -s -j"$(nproc)"
make -s install
ldconfig
hash -r
echo "==> installed: $(command -v airodump-ng)"
airodump-ng --help 2>&1 | sed -n 2p
LIB="$(ldd "$(command -v airodump-ng)" | awk '/libaircrack-osdep/ {print $3}')"
echo "==> osdep library: $LIB"
case "$LIB" in
  /usr/local/lib/*) ;;
  *) echo "ERROR: airodump-ng loads $LIB instead of the patched /usr/local/lib copy" >&2; exit 1 ;;
esac
