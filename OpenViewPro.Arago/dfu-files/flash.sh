#!/bin/bash

# WSL users must add dfu-util.exe to the Windows path
# WSL users must install a WinUSB driver to support DFU mode

# nix based users may need to run with sudo

# TI's support recommends installing the DFU driver "WinUSB" through a tool named zadig
# TI has a branded DFU driver for Stellaris boards which works but will need updated via Windows Device Manager twice.
# Once for the first connection, and once more after the r5 core is loaded with firmware.

is_wsl2() {
    grep -q WSL2 /proc/version
}

check_if_binary_exists() {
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
        if corrected_dfu_util -l | grep -q $1; then
            echo "DFU mode device $value found."
            return
        fi
        sleep 1.5
    done
    echo "Unable to find USB dfu location. Please ensure device is connected in DFU mode and driver is properly assigned."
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

corrected_dfu_util() {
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

echo "Loading initial tiboot3.bin to R5 core RAM."
find_file "./dfu-tiboot3-j722s-hs-fs-evm-r5.bin"
find_dfu_name "bootloader"
corrected_dfu_util -R -a bootloader -D ./dfu-tiboot3-j722s-hs-fs-evm-r5.bin

# At this step, the device may need re-assigned to TI's driver again.
# Should have tispl.bin and u-boot.img locations available at this step.
# These images are loaded into RAM which will allow us to run the dfu command during this u-boot.img instance, allowing access to the NOR and EMMC.
echo "Loading A53 binaries to RAM."
find_file "./dfu-tispl.bin"
find_dfu_name "tispl.bin"
corrected_dfu_util -R -a tispl.bin -D ./dfu-tispl.bin

find_file "./dfu-u-boot.img"
find_dfu_name "u-boot.img"
corrected_dfu_util -R -a u-boot.img -D ./dfu-u-boot.img

# The custom dfu-u-boot image automatically provides access to the NOR.
# Should have NOR locations available at this step. The NOR images are tispl.bin and u-boot.img.
echo "Loading tiboot3.bin to NOR"
find_file "./tiboot3.bin"
find_dfu_name "tiboot3.bin"
corrected_dfu_util -a tiboot3.bin -D ./tiboot3.bin

echo "Loading tispl.bin to NOR"
find_file "./tispl.bin"
find_dfu_name "tispl.bin"
corrected_dfu_util -a tispl.bin -D ./tispl.bin

echo "Loading u-boot.img to NOR"
find_file "./u-boot.img"
find_dfu_name "u-boot.img"
corrected_dfu_util -R -a u-boot.img -D ./u-boot.img

# After the NOR images are flashed, the setup automatically provides access to the EMMC.
# Finally update the EMMC ext4.
echo "Loading rootfs to EMMC"
find_file "./hlio-image-openviewpro-base-j722s-evm.ext4"
find_dfu_name "rootfs"
corrected_dfu_util -R -a rootfs -D ./hlio-image-openviewpro-base-j722s-evm.ext4
