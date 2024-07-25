#!/bin/bash

WORKDIR=$(pwd)

YOCTO_DIR="${WORKDIR}/yocto"

# Yocto (kirkstone) dependencies for Ubuntu 22.04
# Always keep dependencies up to date
sudo apt update -y
sudo apt install gawk wget git diffstat unzip texinfo gcc build-essential chrpath socat cpio -y
sudo apt install python3 python3-pip python3-pexpect xz-utils debianutils iputils-ping python3-git python3-jinja2 libegl1-mesa libsdl1.2-dev xterm python3-subunit mesa-common-dev zstd liblz4-tool -y
sudo apt install make xsltproc docbook-utils fop dblatex xmlto -y
sudo apt install libmpc-dev libgmp-dev -y
sudo apt install build-essential libncurses-dev libyaml-dev libssl-dev -y
sudo apt install python-is-python3 -y
sudo apt install coreutils bsdmainutils sed curl bc lrzsz corkscrew cvs subversion mercurial nfs-common nfs-kernel-server libarchive-zip-perl dos2unix texi2html diffstat libxml2-utils tofrodos -y
sudo apt install gcc-multilib lz4 pylint lzop -y
sudo apt install u-boot-tools -y

# Init
git clone https://git.ti.com/git/arago-project/oe-layersetup.git ${YOCTO_DIR}
cd ${YOCTO_DIR}
git pull

# Symlink meta-openviewpro layer into correct location
mkdir -p ${YOCTO_DIR}/sources
ln -s ${WORKDIR}/meta-openviewpro ${YOCTO_DIR}/sources/.

./oe-layertool-setup.sh -f ${WORKDIR}/openviewpro-processor-sdk-analytics-09.02.00-config.txt

# source the yocto env
cd build
. conf/setenv

# Build
IMAGE="hlio-image-openviewpro-base"

export MACHINE=j722s-evm

# Limit threads and cores to prevent using the harddrive swap space
echo 'BB_NUMBER_THREADS = "4"' >> conf/local.conf
echo 'PARALLEL_MAKE = "-j 4"' >> conf/local.conf

# Generate the ext4 file for USB DFU flashing
echo 'IMAGE_FSTYPES:append = " ext4"' >> conf/local.conf

#echo 'ARAGO_BRAND = "adas"' >> conf/local.conf
#echo "ARAGO_RT_ENABLE = \"1\"" >> conf/local.conf

#echo "PREFERRED_PROVIDER_wpa-supplicant = \"summit-supplicant-lwb-if\"" >> conf/local.conf
#echo "PREFERRED_PROVIDER_wpa-supplicant-cli = \"summit-supplicant-lwb-if-cli\"" >> conf/local.conf
#echo "PREFERRED_PROVIDER_wpa-supplicant-passphrase = \"summit-supplicant-lwb-if-passphrase\"" >> conf/local.conf
#echo "LWB_REGDOMAIN = \"US\"" >> conf/local.conf
#echo "PREFERRED_RPROVIDER_wireless-regdb-static = \"60-radio-firmware-usb-usb\"" >> conf/local.conf

bitbake ${IMAGE}
bitbake -c populate_sdk ${IMAGE}

if [ "$1" != "skip_image" ]; then
    echo "Moving build output files to ${WORKDIR}/${IMAGE}"
    rm -r ${WORKDIR}/${IMAGE}
    mkdir ${WORKDIR}/${IMAGE}

    cp ${WORKDIR}/dfu-files/flash.ps1                                          ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/flash.sh                                           ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/dfu-tiboot3-j722s-hs-fs-evm-r5.bin                 ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/dfu-tispl.bin                                      ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/dfu-u-boot.img                                     ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/boot_settings_dfu.jpg                              ${WORKDIR}/${IMAGE}/.
    cp ${WORKDIR}/dfu-files/boot_settings_xspi.jpg                             ${WORKDIR}/${IMAGE}/.

    cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/tiboot3.bin              ${WORKDIR}/${IMAGE}/.
    cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/tispl.bin                ${WORKDIR}/${IMAGE}/.
    cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/u-boot.img               ${WORKDIR}/${IMAGE}/.
    cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/${IMAGE}-${MACHINE}.ext4 ${WORKDIR}/${IMAGE}/.

    cp ${YOCTO_DIR}/build/deploy-ti/sdk/arago-2023.10-toolchain-2023.10.sh     ${WORKDIR}/${IMAGE}/.

    echo "Pakaging files to ${WORKDIR}/${IMAGE}.zip"
    rm ${WORKDIR}/${IMAGE}.zip
    cur_dir=$(pwd)
    cd ${WORKDIR}/${IMAGE}
    zip -r ${WORKDIR}/${IMAGE}.zip ./*
    cd ${cur_dir}
fi
