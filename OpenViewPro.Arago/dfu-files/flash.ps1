# TI's driver is called Stellaris Device Firmware Upgrade.
# TI's support recommends installing the DFU driver "WinUSB" through a tool named zadig.
# dfu-util.exe should be added to PATH

if ((Get-Command "dfu-util.exe" -ErrorAction SilentlyContinue) -eq $null) 
{ 
   Write-Host "Unable to find dfu-util.exe in your PATH"
}

function find_dfu_name {
    param ($value)
    echo "Looking for USB dfu location: $value"
    for (($i = 0); $i -lt 5; $i++)
    {
        $result = dfu-util.exe -l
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

# Should have visible the bootloader image location at this step.
echo "Loading initial tiboot3.bin to R5 core RAM."
find_file ".\dfu-tiboot3-j722s-hs-fs-evm-r5.bin"
find_dfu_name "bootloader"
dfu-util.exe -R -a bootloader -D .\dfu-tiboot3-j722s-hs-fs-evm-r5.bin

# At this step, the device may need re-assigned to TI's driver again.
# Should have tispl.bin and u-boot.img locations available at this step.
# These images are loaded into RAM which will allow us to run the dfu command during this u-boot.img instance, allowing access to the NOR and EMMC.
echo "Loading A53 binaries to RAM."
find_file ".\dfu-tispl.bin"
find_dfu_name "tispl.bin"
dfu-util.exe -R -a tispl.bin -D .\dfu-tispl.bin

find_file ".\dfu-u-boot.img"
find_dfu_name "u-boot.img"
dfu-util.exe -R -a u-boot.img -D .\dfu-u-boot.img

# The custom dfu-u-boot image automatically provides access to the NOR.
# Should have NOR locations available at this step. The NOR images are tispl.bin and u-boot.img.
echo "Loading tiboot3.bin to NOR"
find_file ".\tiboot3.bin"
find_dfu_name "tiboot3.bin"
dfu-util.exe -a tiboot3.bin -D .\tiboot3.bin

echo "Loading tispl.bin to NOR"
find_file ".\tispl.bin"
find_dfu_name "tispl.bin"
dfu-util.exe -a tispl.bin -D .\tispl.bin

echo "Loading u-boot.img to NOR"
find_file ".\u-boot.img"
find_dfu_name "u-boot.img"
dfu-util.exe -R -a u-boot.img -D .\u-boot.img

# After the NOR images are flashed, the setup automatically provides access to the EMMC.
# Finally update the EMMC ext4.
echo "Loading rootfs to EMMC"
find_file ".\hlio-image-openviewpro-base-j722s-evm.ext4"
find_dfu_name "rootfs"
dfu-util.exe -R -a rootfs -D .\hlio-image-openviewpro-base-j722s-evm.ext4
