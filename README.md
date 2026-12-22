# psyche-gki-kernel

Build **Linux 6.18.32 (ACK GKI)** for the Xiaomi 12X (`psyche`, SM8250-AC) on GitHub Actions, with:

- **KernelSU-Next — GKI image mode**: `dev` branch integrated into `drivers/kernelsu` (kernel built-in, not LKM)
- **Droidspaces GKI support**: GKI 6.12+ sysvipc kABI patch + the config options from
  [Droidspaces Kernel-Configuration](https://github.com/ravindu644/Droidspaces-OSS/blob/main/Documentation/Kernel-Configuration.md)
  for GKI 6.12+
- Base source: [hanliu660-gif/android_kernel_xiaomi_psyche](https://github.com/hanliu660-gif/android_kernel_xiaomi_psyche) (`main`, 6.18.32)

## How it works

`Scripts/prepare.sh`:

1. `git clone --depth 1` the kernel source into `src/`
2. apply `patches/droidspaces-gki-6.12-sysvipc-kabi.patch` (`include/linux/sched.h`, keeps task_struct layout)
3. clone KernelSU-Next (`dev`) into `src/KernelSU`, symlink `drivers/kernelsu`, hook it into
   `drivers/Makefile` + `drivers/Kconfig` (same mechanics as `KernelSU-Next/kernel/setup.sh`)
4. enable the options in `scripts/defconfig-fragment.txt` inside `psyche/defconfig`

The workflow then runs the upstream `build-psyche.sh` (LLVM 18, LTO thin, CFI), which
emits the kernel `Image`, the transformed `sm8250-xiaomi-psyche-6.18.dtb`, and
`out/modules/*.ko` (kernel modules + 93 external modules).

## Options enabled in `psyche/defconfig`

Required for Droidspaces:

```
SYSVIPC, POSIX_MQUEUE, IPC_NS, PID_NS, DEVTMPFS (already y), NETFILTER_XT_MATCH_ADDRTYPE
```

Optional / useful (also from the Droidspaces GKI doc):

```
USER_NS, IP6_NF_NAT, IP6_NF_TARGET_MASQUERADE, IP_NF_TARGET_REJECT, IP6_NF_TARGET_REJECT,
NETFILTER_XT_TARGET_LOG, NETFILTER_XT_MATCH_RECENT, IP_SET, IP_SET_HASH_IP, IP_SET_HASH_NET,
NETFILTER_XT_SET, MACVLAN
```

KernelSU:

```
KPROBES, KSU   (EXT4_FS and KALLSYMS_ALL were already y)
```

Intentionally **not** enabled, per Droidspaces GKI doc: `CFS_BANDWIDTH`, `CGROUP_PIDS`
(they move scheduler/cgroup struct fields and no kABI patch covers that; without them the
container just skips CPU/pids limits — everything else works).

## Build output (Actions artifact)

- `Image` — arm64 kernel image
- `sm8250-xiaomi-psyche-6.18.dtb` — processed device tree (board layout, UFS ICE, etc.)
- `modules.tar.gz` — all `.ko` (kernel modules + external drivers: kgsl, touch, camera,
  panel/backlight, wlan-shim, NXP NFC, goodix fp, aw8697, …)
- `SHA256SUMS`

## Next steps (not in this repo yet)

The upstream README notes `Image`/`dtb`/modules **cannot be flashed directly** as `boot.img`.
A flashable package still needs the matching ramdisk, module layout, and device firmware.
Also required on device: KernelSU-Next Manager APK matching the kernel (`dev` build) and
Droidspaces 7.3.x app. Always keep a backup of the stock `boot.img` before flashing.

## AnyKernel3 zip

The workflow also builds `psyche-6.18.32-ksunext-droidspaces-AK3.zip`:

- `anykernel.sh` — device check `psyche`, `BLOCK=auto`, `IS_SLOT_DEVICE=auto`, `dump_boot`/`write_boot`;
  after unpacking the boot ramdisk it injects all 93 `.ko` + depmod output (`modules.dep/alias/softdep/order/builtin/load`)
  into `$RAMDISK/lib/modules` so first-stage init loads them (AOSP init reads `/lib/modules/modules.load`)
- `Image` — kernel (embedded DTB)
- `modules/vendor/lib/modules/*` — also used for `do.modules=1` + `do.systemless=1`

Generate locally from artifacts: `scripts/package_ak3.sh artifacts`

Note: flashing the zip still requires unlocked bootloader + recovery/KernelSU flash support;
always keep a backup of the stock `boot` image first.
