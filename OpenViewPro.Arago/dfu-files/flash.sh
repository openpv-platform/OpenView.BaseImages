#!/bin/bash

# WSL users must add dfu-util.exe to the Windows path
# WSL users must install a WinUSB driver to support DFU mode

# nix based users may need to run with sudo

# TI's support recommends installing the DFU driver "WinUSB" through a tool named zadig
# TI has a branded DFU driver for Stellaris boards which works but will need updated via Windows Device Manager twice.
# Once for the first connection, and once more after the r5 core is loaded with firmware.

vidpid="0451:6165"
use_fastboot=0

function is_wsl2 {
    grep -q WSL2 /proc/version
}

function check_if_binary_exists {
    binary_name=$1
    ret_true=0
    ret_false=1

    if type $binary_name 2> /dev/null > /dev/null; then
        return $ret_true
    else
        return $ret_false
    fi
}

function find_dfu_name {
    echo "Looking for USB dfu location: $1"
    for i in $(seq 1 5)
    do
        if corrected_dfu_util -d $vidpid -l | grep -q $1; then
            echo "DFU mode device $value found."
            return
        fi
        sleep 1.5
    done
    echo "Unable to find USB dfu location. Please ensure device is connected in DFU mode and driver is properly assigned."
    exit
}

function wait_on_dfu_name {
    echo "Waiting for $1..."
    for i in $(seq 1 100)
    do
        echo -n "."
        if corrected_dfu_util -d $vidpid  -l | grep -q $1; then
            echo "DFU mode device $value found."
            return
        fi
        sleep 1.5
    done
    echo "ERROR: DFU device did not return after flashing."
    exit
}

function find_file {
    if [ ! -f "$1" ]; then
        echo "Could not find file: $1"
        exit 1
    else
        echo "Found file: $1"
    fi
}

function corrected_dfu_util {
    wsl_dfu_util="dfu-util.exe"
    dfu_util="dfu-util"

    if is_wsl2; then
        if check_if_binary_exists $wsl_dfu_util; then
            "$wsl_dfu_util" $@
        else
            echo "Please add dfu-util.exe to the Windows path and re-start WSL instance."
        fi
    else
        if check_if_binary_exists $dfu_util; then
            "$dfu_util" $@
        else
            echo "Please install dfu-util package."
        fi
    fi
}

function corrected_fastboot {
    wsl_fast_boot="fastboot.exe"
    fast_boot="fastboot"

    if is_wsl2; then
        if check_if_binary_exists $wsl_fast_boot; then
            "$wsl_fast_boot" $@
        else
            echo "Please add fastboot.exe to the Windows path and re-start WSL instance."
        fi
    else
        if check_if_binary_exists $fast_boot; then
            "$fast_boot" $@
        else
            echo "Please install fastboot package from android SDK platform tools."
        fi
    fi
}

function find_fastboot_name {
    echo "Looking for USB fastboot device: $1"
    for i in $(seq 1 5)
    do
        if corrected_fastboot devices | grep -q $1; then
            echo "Fastboot device $value found."
            return
        fi
        sleep 1.5
    done
    echo "Unable to find USB fastboot device. Please ensure ADB fastboot driver is installed."
    exit
}

echo "Loading initial tiboot3.bin to R5 core RAM."
find_file "./dfu-tiboot3-j722s-hs-fs-evm-r5.bin"
find_dfu_name "bootloader"
corrected_dfu_util -d $vidpid -R -a bootloader -D ./dfu-tiboot3-j722s-hs-fs-evm-r5.bin

# At this step, the device may need re-assigned to TI's driver again.
# Should have tispl.bin and u-boot.img locations available at this step.
# These images are loaded into RAM which will allow us to run the dfu command during this u-boot.img instance, allowing access to the NOR and EMMC.
echo "Loading A53 binaries to RAM."
find_file "./dfu-tispl.bin"
find_dfu_name "tispl.bin"
corrected_dfu_util -d $vidpid -R -a tispl.bin -D ./dfu-tispl.bin

find_file "./dfu-u-boot.img"
find_dfu_name "u-boot.img"
if [ "$use_fastboot" -eq 0 ]; then
    corrected_dfu_util -d $vidpid -R -a u-boot.img -D ./dfu-u-boot.img
else
    corrected_dfu_util -d $vidpid -R -a u-boot.img -D ./dfu-u-boot-fastboot.img
fi;

# The custom dfu-u-boot image automatically provides access to the NOR.
# Should have NOR locations available at this step.
echo "Loading tiboot3.bin to NOR"
find_file "./tiboot3.bin"
find_dfu_name "tiboot3.bin"
corrected_dfu_util -d $vidpid -a tiboot3.bin -D ./tiboot3.bin

echo "Loading tispl.bin to NOR"
find_file "./fitImage"
find_dfu_name "tispl.bin"
corrected_dfu_util -d $vidpid -R -a tispl.bin -D ./fitImage

echo "Loading wic.gz to RAM"
find_file "./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz"
if [ "$use_fastboot" -eq 0 ]; then
    find_dfu_name "wic.gz"
    corrected_dfu_util -d $vidpid -R -a wic.gz -D ./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz
else
    find_fastboot_name "fastboot"
    corrected_fastboot stage ./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz
    corrected_fastboot continue
fi;

echo "Writing wic.gz to emmc."
wait_on_dfu_name "finished"
#Disconnect from device
corrected_dfu_util -d $vidpid -e

echo "Finished flashing device."