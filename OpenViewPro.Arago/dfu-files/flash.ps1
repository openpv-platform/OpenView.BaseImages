# TI's driver is called Stellaris Device Firmware Upgrade.
# TI's support recommends installing the DFU driver "WinUSB" through a tool named zadig.
# dfu-util.exe should be added to PATH

$vidpid="0451:6165"
$use_fastboot=0

if ((Get-Command "dfu-util.exe" -ErrorAction SilentlyContinue) -eq $null) 
{ 
   Write-Host "Unable to find dfu-util.exe in your PATH"
}

function find_dfu_name {
    param ($value)
    echo "Looking for USB dfu location: $value"
    for (($i = 0); $i -lt 5; $i++)
    {
        $result = dfu-util.exe -d $vidpid -l
        if ($result -Match $value)
        {
            echo "DFU mode device $value found."
            return
        }
        Start-Sleep -Seconds 1.5
    }
    echo "Unable to find USB dfu location. Please ensure device is connected in DFU mode and driver is properly assigned."
    exit
}

function wait_on_dfu_name {
    param ($value)
    echo "Waiting for $value..."
    for (($i = 0); $i -lt 100; $i++)
    {
        Write-Host "." -NoNewLine
        $result = dfu-util.exe -d $vidpid -l
        if ($result -Match $value)
        {
            echo "DFU mode device $value found."
            return
        }
        Start-Sleep -Seconds 1.5
    }
    echo "ERROR: DFU device did not return after flashing."
    exit
}

function find_file {
    param ($value)
    if(!(Test-Path "$value")){
        echo "Could not find file: $value"
        exit
    }
    else {
        echo "Found file: $value"
    }
}

function find_fastboot_name {
    param ($value)
    echo "Looking for USB fastboot device: $value"
    for (($i = 0); $i -lt 5; $i++)
    {
        $result = fastboot.exe devices
        if ($result -Match $value)
        {
            echo "Fastboot device $value found."
            return
        }
        Start-Sleep -Seconds 1.5
    }
    echo "Unable to find USB fastboot device. Please ensure ADB fastboot driver is installed."
    exit
}

# Should have visible the bootloader image location at this step.
echo "Loading initial tiboot3.bin to R5 core RAM."
find_file ".\dfu-tiboot3-j722s-hs-fs-evm-r5.bin"
find_dfu_name "bootloader"
dfu-util.exe -d $vidpid -R -a bootloader -D .\dfu-tiboot3-j722s-hs-fs-evm-r5.bin

# At this step, the device may need re-assigned to TI's driver again.
# Should have tispl.bin and u-boot.img locations available at this step.
# These images are loaded into RAM which will allow us to run the dfu command during this u-boot.img instance, allowing access to the NOR and EMMC.
echo "Loading A53 binaries to RAM."
find_file ".\dfu-tispl.bin"
find_dfu_name "tispl.bin"
dfu-util.exe -d $vidpid -R -a tispl.bin -D .\dfu-tispl.bin

find_file ".\dfu-u-boot.img"
find_dfu_name "u-boot.img"
if ($use_fastboot -eq 0) {
    dfu-util.exe -d $vidpid -R -a u-boot.img -D .\dfu-u-boot.img
} else {
    dfu-util.exe -d $vidpid -R -a u-boot.img -D .\dfu-u-boot-fastboot.img
}

# The custom dfu-u-boot image automatically provides access to the NOR.
# Should have NOR locations available at this step.
echo "Loading tiboot3.bin to NOR"
find_file ".\tiboot3.bin"
find_dfu_name "tiboot3.bin"
dfu-util.exe -d $vidpid -a tiboot3.bin -D .\tiboot3.bin

echo "Loading tispl.bin to NOR"
find_file ".\fitImage"
find_dfu_name "tispl.bin"
dfu-util.exe -d $vidpid -R -a tispl.bin -D .\fitImage

echo "Loading wic.gz to RAM"
find_file "./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz"
if ($use_fastboot -eq 0) {
    find_dfu_name "wic.gz"
    dfu-util.exe -d $vidpid -R -a wic.gz -D ./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz
} else {
    find_fastboot_name "fastboot"
    fastboot.exe stage ./hlio-image-openviewpro-base-j722s-evm.rootfs.wic.gz
    fastboot.exe continue
}

echo "Writing wic.gz to emmc."
wait_on_dfu_name "finished"
#Disconnect from device
dfu-util.exe -d $vidpid -e

echo "Finished flashing device."