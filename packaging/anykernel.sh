# AnyKernel3 script for Samsung Galaxy A05m (SM-A055F) - VANILLA zero-root test kernel
# Flashes ONLY the kernel Image into the boot partition.
# No root, no modules, no ramdisk changes.
#
# Usage: zip the AnyKernel3 template (osm0sis/AnyKernel3) together with
# this file as anykernel.sh and the built Image at the zip root, then
# flash from recovery. See VANILLA_BUILD.md for the manual
# (magiskboot / dd) alternative.

## AnyKernel setup
# begin properties
properties() { '
kernel.string=Skydiver727 a05m VANILLA zero-root cam-test
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=SM-A055F
device.name2=a05m
device.name3=a05
device.name4=mt6768
device.name5=S96818AA1
supported.versions=14
supported.patchlevels=
supported.vendor=
'; } # end properties

# shell variables
block=/dev/block/by-name/boot;
is_slot_device=0;
ramdisk_compression=auto;

## AnyKernel methods (leave these untouched)
. tools/ak3-core.sh;
dump_boot;
write_boot;
## end of methods

# AnyKernel install
dump_boot;

# Replace the kernel Image in the boot image
write_boot;

# Reset permissions
reset_ak;

## end of install
