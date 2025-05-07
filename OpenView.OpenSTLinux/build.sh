#!/usr/bin/bash

bsp_version_info=$1
build_docker=$2
codesys=$3

if [ "$bsp_version_info" = "" ]; then
    bsp_version_info="unknown"
fi

echo Building Image=${bsp_version_info} UpdateDocker=${build_docker} Codesys=${codesys}

distro_name_long=hlio-rcd
distro_name_short=hliorcd

if [ "$codesys" = "yes" ]; then
    distro_name_long=hlio-rcd-codesys
    distro_name_short=hliorcdcodesys
fi

# Reset $1 for bitbake compatibility
shift $#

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

current_directory=$(pwd)
# TODO: Check running directory.  Must be OpenView.OpenSTLinux

# Run bitbake and populate sdk
# Note: envsetup.sh moves into "build" directory, must move back on completion
DISTRO=$distro_name_long MACHINE=stm32mp1-hlio-rcd EULA_stm32mp1hliorcd=1 source layers/meta-st/scripts/envsetup.sh
echo 'CONNECTIVITY_CHECK_URIS = "https://www.google.com/"' > conf/sanity.conf
bitbake hlio-image-rcd-base

if [ "$build_docker" = "yes" ]; then
    bitbake -c populate_sdk hlio-image-rcd-base
fi

cd $current_directory

# Run bitbake and build the ota image
DISTRO=hlio-rcd-ota MACHINE=stm32mp1-hlio-rcd-ota EULA_stm32mp1hliorcdota=1 source layers/meta-st/scripts/envsetup.sh
bitbake hlio-image-rcd-ota
cd $current_directory

# Run packaging
# Collect the image
echo Packaging the image:
working_directory=$current_directory/image
echo $working_directory
rm -rf $working_directory
mkdir $working_directory

cd ./build-${distro_name_short}-stm32mp1-hlio-rcd/tmp-glibc/deploy/images/stm32mp1-hlio-rcd/
cp ./flashlayout_hlio-image-rcd-base/trusted/FlashLayout_emmc_stm32mp157a-right_cost_display-mx-trusted.tsv $working_directory
cp -R ./arm-trusted-firmware/ $working_directory
cp -R ./fip/ $working_directory
cp ./st-image-bootfs-${distro_name_long}-stm32mp1-hlio-rcd.ext4 $working_directory
cp ./hlio-image-rcd-base-${distro_name_long}-stm32mp1-hlio-rcd.ext4 $working_directory
cp ./hlio-image-rcd-empty-${distro_name_long}-stm32mp1-hlio-rcd.ext4 $working_directory
cp $current_directory/flash.sh $working_directory
cd $working_directory

# Zip the image
rm -f ../image.*.zip
zip -r ../image.zip *
cd $current_directory
rm -rf $working_directory

# Collect the ota image
echo Packaging the ota image:
working_directory=$current_directory/ota
echo $working_directory
rm -rf $working_directory
mkdir $working_directory
./layers/meta-st/meta-hlio-rcd/ota-files/prepare-ramdisk.sh "./build-hliorcdota-stm32mp1-hlio-rcd-ota/tmp-glibc/deploy/images/stm32mp1-hlio-rcd-ota/hlio-image-rcd-ota-hlio-rcd-ota-stm32mp1-hlio-rcd-ota.cpio" $working_directory
cp $current_directory/upgrade.sh $working_directory
cp $current_directory/upgrade_start.sh $working_directory
cd $working_directory

# Zip the ota image
rm -f ../ota.*.zip
zip -r ../ota.zip *
cd $current_directory
rm -rf $working_directory

# Move to output
rm -rf BuildOutputs
mkdir BuildOutputs
mv image.zip BuildOutputs/image.$bsp_version_info.zip
mv ota.zip BuildOutputs/ota.$bsp_version_info.zip
if [ "$codesys" = "yes" ]; then
    cp DistributionCodesys.release.json BuildOutputs/Distribution.release.json
    cp DistributionUpgradeCodesys.release.json BuildOutputs/DistributionUpgrade.release.json
else
    cp Distribution.release.json BuildOutputs/Distribution.release.json
    cp DistributionUpgrade.release.json BuildOutputs/DistributionUpgrade.release.json
fi

if [ "$build_docker" = "yes" ]; then
    # Zip the sdk
    echo
    echo "Moving SDK files to Docker Build Directory"
    mv build-${distro_name_short}-stm32mp1-hlio-rcd/tmp-glibc/deploy/sdk/hlio-image-rcd-base-${distro_name_long}-stm32mp1-hlio-rcd-x86_64-toolchain-4.0.2-snapshot.sh $current_directory/../Utilities/OpenView_SDK/toolchain.sh
    DOCKER_NAME=openpv/openview_sdk_4_0:${bsp_version_info}
    DOCKER_QT_NAME=openpv/openview_qt_creator_4_0:${bsp_version_info}

    echo Building ${DOCKER_NAME}
    cd  $current_directory/../Utilities/OpenView_SDK
    docker build -t ${DOCKER_NAME} .

    echo Building ${DOCKER_QT_NAME}
    cd $current_directory/../Utilities/OpenView_SDK_QT_Creator
    chmod +x entrypoint.sh
    docker build --build-arg from_name=${DOCKER_NAME} -t ${DOCKER_QT_NAME} .
fi
