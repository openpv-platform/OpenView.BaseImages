#/bin/bash
set -e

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

correct_stm32_programmer() {
    wsl_stm_programmer="STM32_Programmer_CLI.exe"
    wsl_direct_stm_programmer="/mnt/c/Program Files/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin/STM32_Programmer_CLI.exe"
    linux_stm_programmer="STM32_Programmer_CLI"
    linux_direct_stm_programmer="$HOME/STMicroelectronics/STM32Cube/STM32CubeProgrammer/bin/STM32_Programmer_CLI"

    if is_wsl2; then
        # If the stm programmer binary isn't on the wsl path, then we try to use it directly in the default install
        #  location on windows.
        if check_if_binary_exists $wsl_stm_programmer; then
            "$wsl_stm_programmer" $@
        else
            "$wsl_direct_stm_programmer" $@
        fi
    else
        # If the stm programmer binary isn't on the path, then we will try to use it directly in the default install
        # location.
        if check_if_binary_exists $linux_stm_programmer; then
            "$linux_stm_programmer" $@
        else
            "$linux_direct_stm_programmer" $@
        fi
    fi
}

if [ "$(dirname $0)" != "." ]; then
    # If the script is being run from a different directory, make sure that we cd into its home directory before we run
    #  the script
    cd "$(dirname $0)"
fi

correct_stm32_programmer \
    -c port=usb1 \
    -w FlashLayout_emmc_stm32mp157a-right_cost_display-mx-trusted.tsv
