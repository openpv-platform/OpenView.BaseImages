#/bin/bash

# Validated origin BSP version
BSP_ORIGIN_VERSION=2023-09-07T080255.kirkstone.387e4f0

# Check origin BSP version and fail mismatch

# Remove flash resize utility to save space in /boot
rm -f /boot/st-image-resize-initrd

# Get number of 1K blocks free in /boot
BOOT_DISK_FREE=`df -k --output=avail /boot | awk 'NR==2 {print $1}'`

# Check if enough space free for upgrade kernel and filesystem
###TODO###

# Capture unit type from old or new overlay structure
OVERLAY_METHOD=0
SCREEN_SIZE=0
if [ -f "/boot/overlays/active_screen-overlay.dtbo" ]; then
    OVERLAY_METHOD=2
    diff /boot/overlays/active_screen-overlay.dtbo /boot/overlays/5-inch-screen-overlay.dtbo
    if [ $? -eq 0 ]; then SCREEN_SIZE=5; fi

    diff /boot/overlays/active_screen-overlay.dtbo /boot/overlays/7-inch-screen-overlay.dtbo
    if [ $? -eq 0 ]; then SCREEN_SIZE=7; fi

    diff /boot/overlays/active_screen-overlay.dtbo /boot/overlays/10-inch-screen-overlay.dtbo
    if [ $? -eq 0 ]; then SCREEN_SIZE=10; fi
else
    OVERLAY_METHOD=1
    if [ -f "/boot/overlays/active_7-inch-screen-overlay.dtbo" ]; then
        SCREEN_SIZE=7
    else
        SCREEN_SIZE=5
    fi
fi

echo "Unit detected is $SCREEN_SIZE"
echo $SCREEN_SIZE > /boot/overlays/SCREEN_SIZE.txt

# Copy upgrade kernel and filesystem to /boot/ota
mkdir -p /boot/ota
cp uImage-ota /boot/ota/.
cp uRamdisk /boot/ota/.

# Copy upgrade start script to /boot/ota/start.sh
cp upgrade_start.sh /boot/ota/start.sh

# Backup original extlinux.conf
cp /boot/extlinux/extlinux.conf /boot/extlinux/extlinux.conf.backup

# Write extlinux.conf to boot upgrade image
echo -e "TIMEOUT 0"                  > /boot/extlinux/extlinux.conf.temp
echo -e "LABEL Hlio-RCD"            >> /boot/extlinux/extlinux.conf.temp
echo -e "\t KERNEL /ota/uImage-ota" >> /boot/extlinux/extlinux.conf.temp
echo -e "\t INITRD /ota/uRamdisk"   >> /boot/extlinux/extlinux.conf.temp
echo -e "\t FDTDIR /"               >> /boot/extlinux/extlinux.conf.temp
### Conditional for old bsp and new bsp structure
if [ $OVERLAY_METHOD -eq 1 ]; then
    echo -e "\t FDTOVERLAYS /overlays/active_7-inch-screen-overlay.dtbo /overlays/active_m4-can-overlay.dtbo" >> /boot/extlinux/extlinux.conf.temp
elif [ $OVERLAY_METHOD -eq 2 ]; then
    echo -e "\t FDTOVERLAYS /overlays/active_screen-overlay.dtbo /overlays/active_m4-can-overlay.dtbo" >> /boot/extlinux/extlinux.conf.temp
fi
echo -e "\t APPEND rootwait rw console=ttySTM0,115200" >> /boot/extlinux/extlinux.conf.temp

# Reboot
mv /boot/extlinux/extlinux.conf.temp  /boot/extlinux/extlinux.conf
sync
sleep 2
reboot
