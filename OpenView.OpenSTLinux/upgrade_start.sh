#/bin/bash
# This script is placed in /boot/ota/start.sh
# This script will execute the upgrade of bootfs and rootfs

# Validated origin BSP version
BSP_ORIGIN_VERSION=2023-09-07T080255.kirkstone.387e4f0

# Run Upgrade UI Application
BootDisplayApp &
echo "Starting BSP Upgrade" > /tmp/workingtext.txt
sleep 2

# Move to upgrade folder already prepared
cd /mnt/rootfs/usr/local/Ahsoka/upgrade/

# Make upgrade scripts executable
chmod +x *.sh

# Capture unit type from old overlay structure
SCREEN_SIZE=$(cat "/mnt/bootfs/overlays/SCREEN_SIZE.txt")
echo "Screen size detected is: $SCREEN_SIZE" > /tmp/workingtext.txt
sleep 2

# Run bootfs upgrade
echo "Writing bootfs" > /tmp/workingtext.txt
./bootfs.sh
echo "Finished bootfs" > /tmp/workingtext.txt
sleep 2

# Run rootfs upgrade
echo "Writing rootfs" > /tmp/workingtext.txt
./rootfs.sh
echo "Finished rootfs" > /tmp/workingtext.txt
sleep 2

# Restore and upgrade extlinux.conf
echo -e "TIMEOUT 0"                  > /mnt/bootfs/extlinux/extlinux.conf.temp
echo -e "LABEL Hlio-RCD"            >> /mnt/bootfs/extlinux/extlinux.conf.temp
echo -e "\t KERNEL /uImage"         >> /mnt/bootfs/extlinux/extlinux.conf.temp
echo -e "\t FDTDIR /"               >> /mnt/bootfs/extlinux/extlinux.conf.temp
echo -e "\t FDTOVERLAYS /overlays/active_screen-overlay.dtbo /overlays/active_m4-can-overlay.dtbo" >> /mnt/bootfs/extlinux/extlinux.conf.temp
echo -e "\t APPEND root=PARTUUID=491f6117-415d-4f53-88c9-6e0de54deac6 rootwait rw quiet init=\"/sbin/hlio-init.sh\"  console=ttySTM0,115200" >> /mnt/bootfs/extlinux/extlinux.conf.temp

# Set correct overlay active
if [ $SCREEN_SIZE -eq 5 ]; then
    cp /mnt/bootfs/overlays/5-inch-screen-overlay.dtbo /mnt/bootfs/overlays/active_screen-overlay.dtbo
else
    cp /mnt/bootfs/overlays/7-inch-screen-overlay.dtbo /mnt/bootfs/overlays/active_screen-overlay.dtbo
fi

rm /mnt/bootfs/overlays/active_7-inch-screen-overlay.dtbo
rm /mnt/bootfs/overlays/disabled_7-inch-screen-overlay.dtbo

# Make extlinux.conf active to boot back to runtime bsp
mv /mnt/bootfs/extlinux/extlinux.conf.temp /mnt/bootfs/extlinux/extlinux.conf

# Remove /boot/ota directory
rm -rf /mnt/bootfs/ota

# Reboot
sync
echo "Rebooting unit" > /tmp/workingtext.txt
sleep 5
echo "exit" > /tmp/workingtext.txt
reboot
