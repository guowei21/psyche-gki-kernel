### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

### AnyKernel setup
# global properties
properties() { '
kernel.string=Psyche 6.18.32 KernelSU-Next + Droidspaces (guowei21)
do.devicecheck=1
do.modules=1
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=psyche
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties


### AnyKernel install
## boot files attributes
boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
} # end attributes

# boot shell variables
BLOCK=auto;
IS_SLOT_DEVICE=auto;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

# boot install
dump_boot; # use split_boot to skip ramdisk unpack, e.g. for devices with init_boot ramdisk

# psyche 6.18.32 kernel modules -> first-stage ramdisk /lib/modules
ui_print " " "Adding 6.18.32 modules to ramdisk /lib/modules..."
mkdir -p $RAMDISK/lib/modules;
cp -f $AKHOME/modules/vendor/lib/modules/*.ko $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.dep $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.alias $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.softdep $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.order $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.builtin $RAMDISK/lib/modules/;
cp -f $AKHOME/modules/vendor/lib/modules/modules.load $RAMDISK/lib/modules/;
set_perm_recursive 0 0 755 644 $RAMDISK/lib/modules;

write_boot; # use flash_boot to skip ramdisk repack, e.g. for devices with init_boot ramdisk
## end boot install
