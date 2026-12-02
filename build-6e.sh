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
./configure -q --with-experimental
grep -q '^#define CONFIG_LIBNL 1' config.h || { echo "ERROR: configured without libnl; install libnl-3-dev libnl-genl-3-dev" >&2; exit 1; }
make -s -j"$(nproc)"
make -s install
ldconfig
hash -r
echo "==> installed: $(command -v airodump-ng)"
airodump-ng --help 2>&1 | sed -n 2p
