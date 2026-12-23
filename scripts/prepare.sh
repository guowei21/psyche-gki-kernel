#!/usr/bin/env bash
# Prepare the Xiaomi 12X (psyche) ACK 6.18.32 source tree:
#   - Droidspaces GKI 6.12+ sysvipc kABI patch
#   - KernelSU-Next (GKI image mode, integrated into drivers/kernelsu)
#   - Droidspaces + KernelSU options in psyche/defconfig
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

KSU_REPO="${KSU_REPO:-https://github.com/KernelSU-Next/KernelSU-Next.git}"
KSU_REF="${KSU_REF:-dev}"
SRC_REPO="${SRC_REPO:-https://github.com/hanliu660-gif/android_kernel_xiaomi_psyche.git}"

if [ ! -d src ]; then
  echo "[*] Cloning kernel source ${SRC_REPO}"
  git clone --depth 1 "${SRC_REPO}" src
fi
cd src

echo "[*] Applying Droidspaces GKI 6.12+ sysvipc kABI patch"
patch -p1 --forward < ../patches/droidspaces-gki-6.12-sysvipc-kabi.patch

patch -p1 --forward < ../patches/0002-qrtr-allow-vendor-userspace-ns.patch

echo "[*] Integrating KernelSU-Next (${KSU_REF})"
rm -rf KernelSU
git clone --depth 1 --branch "${KSU_REF}" "${KSU_REPO}" KernelSU
ln -sfn ../KernelSU/kernel drivers/kernelsu
grep -q 'kernelsu' drivers/Makefile || printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> drivers/Makefile
grep -q 'drivers/kernelsu/Kconfig' drivers/Kconfig || \
  sed -i 's|^endmenu$|source "drivers/kernelsu/Kconfig"\nendmenu|' drivers/Kconfig

echo "[*] Enabling Droidspaces + KernelSU options in psyche/defconfig"
while IFS= read -r opt; do
  [ -z "${opt}" ] && continue
  ./scripts/config --file psyche/defconfig -e "${opt}"
done < ../scripts/defconfig-fragment.txt

echo "[*] Verify key options"
for k in SYSVIPC POSIX_MQUEUE IPC_NS PID_NS USER_NS NETFILTER_XT_MATCH_ADDRTYPE \
         IP6_NF_NAT IP6_NF_TARGET_MASQUERADE MACVLAN NETFILTER_XT_MATCH_RECENT \
         IP_SET IP_SET_HASH_IP IP_SET_HASH_NET NETFILTER_XT_SET KPROBES KSU; do
  grep -E "^(# )?CONFIG_${k}(=| is not set)" psyche/defconfig || echo "  !! ${k} missing"
done

echo "[*] source prepared"
