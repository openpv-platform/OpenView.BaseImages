#!/bin/bash

bsp_version_info=$1
build_docker=$2

echo  Building Image=${bsp_version_info} UpdateDocker=${build_docker}

# Reset $1 for bitbake compatibility
shift $#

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

./oe-layertool-setup.sh -f ${WORKDIR}/openviewpro-processor-sdk-linux-10_01_08_01-config.txt

# source the yocto env
cd build
. conf/setenv

# Build
IMAGE="hlio-image-openviewpro-base"

PLUGIN_IMAGES="hlio-image-openviewpro-webbrowser \
	hlio-image-openviewpro-docker \
	"

export MACHINE=j722s-evm

# Limit threads and cores to prevent using the harddrive swap space
#echo 'BB_NUMBER_THREADS = "2"' >> conf/local.conf
#echo 'PARALLEL_MAKE = "-j 2"' >> conf/local.conf

echo 'INHERIT += "rm_work"' >> conf/local.conf

#echo 'ARAGO_BRAND = "edgeai"' >> conf/local.conf

#echo "PREFERRED_PROVIDER_wpa-supplicant = \"summit-supplicant-lwb-if\"" >> conf/local.conf
#echo "PREFERRED_PROVIDER_wpa-supplicant-cli = \"summit-supplicant-lwb-if-cli\"" >> conf/local.conf
#echo "PREFERRED_PROVIDER_wpa-supplicant-passphrase = \"summit-supplicant-lwb-if-passphrase\"" >> conf/local.conf
#echo "LWB_REGDOMAIN = \"US\"" >> conf/local.conf
#echo "PREFERRED_RPROVIDER_wireless-regdb-static = \"60-radio-firmware-usb-usb\"" >> conf/local.conf

bitbake ${IMAGE} ${PLUGIN_IMAGES}

if [ "$build_docker" == "yes" ]; then
	bitbake -c populate_sdk ${IMAGE}
fi

echo "Moving build output files to ${WORKDIR}/${IMAGE}"
rm -r ${WORKDIR}/${IMAGE}
mkdir ${WORKDIR}/${IMAGE}

# Create a dependency list for each plugin image based on the primary image
for plugin_image in $PLUGIN_IMAGES; do
	echo "Finding dependencies for $image_name"
	PACKAGE_NAMES=$(comm -13 ./deploy-ti/images/${MACHINE}/${IMAGE}-${MACHINE}.rootfs.manifest \
	         ./deploy-ti/images/${MACHINE}/${plugin_image}-${MACHINE}.rootfs.manifest | \
			 sed 's/[ ]\{1,\}.*$//' | \
			 sed '/^packagegroup.*$/d')

	# Iterate over each package name in the file
	IPK_LIST=""
	for package_name in $PACKAGE_NAMES; do
		if [[ -n "$package_name" ]]; then
			echo "Searching for IPK file for package: $package_name"

			# Find corresponding .ipk file in build directory.
			# Check only a few levels deep inside our known work directory
			found_files=$(find ${YOCTO_DIR}/build/arago-tmp-default-glibc/deploy/ipk/aarch64/ -maxdepth 1 -type f -name "${package_name}_*.ipk")

			if [[ -n "$found_files" ]]; then
				IPK_LIST="$IPK_LIST $found_files"
				echo "Found IPK File(s):"
				echo "$found_files"
			else
				echo "No IPK file found for package: $package_name"
			fi
		fi
	done

	# If any IPK files were found, zip them into an associated package
	if [[ -n "$IPK_LIST" ]]; then
		ZIP_FILE=${plugin_image}_ipks.zip
		rm -f $ZIP_FILE
		echo "Zipping found IPK files into $ZIP_FILE..."
		zip -j "$ZIP_FILE" $IPK_LIST
		echo "IPK files successfully zipped into $ZIP_FILE"
		echo "Moving $ZIP_FILE to ${WORKDIR}/${IMAGE}"
		cp ${YOCTO_DIR}/build/${ZIP_FILE} ${WORKDIR}/${IMAGE}/.
	else
		echo "No IPK files were found, skipping zipping process."
	fi
done

cp ${WORKDIR}/dfu-files/flash.ps1                                          ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/flash.sh                                           ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/dfu-tiboot3-j722s-hs-fs-evm-r5.bin                 ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/dfu-tispl.bin                                      ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/dfu-u-boot.img                                     ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/boot_settings_dfu.jpg                              ${WORKDIR}/${IMAGE}/.
cp ${WORKDIR}/dfu-files/boot_settings_xspi.jpg                             ${WORKDIR}/${IMAGE}/.

cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/tiboot3.bin              			${WORKDIR}/${IMAGE}/.
#cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/tispl.bin                			${WORKDIR}/${IMAGE}/.
#cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/u-boot.img               			${WORKDIR}/${IMAGE}/.
cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/fitImage               			${WORKDIR}/${IMAGE}/.
cp ${YOCTO_DIR}/build/deploy-ti/images/${MACHINE}/${IMAGE}-${MACHINE}.rootfs.ext4 	${WORKDIR}/${IMAGE}/.

echo "Packaging files to ${WORKDIR}/image.${bsp_version_info}.zip"
rm ${WORKDIR}/image.${bsp_version_info}.zip
cur_dir=$(pwd)
cd ${WORKDIR}/${IMAGE}
zip -r ${WORKDIR}/image.${bsp_version_info}.zip ./*

rm -rf ${WORKDIR}/BuildOutputs
mkdir ${WORKDIR}/BuildOutputs
mv ${WORKDIR}/image.${bsp_version_info}.zip ${WORKDIR}/BuildOutputs/image.${bsp_version_info}.zip

echo "Copy Spark Manifest to Output"
cp ${WORKDIR}/Distribution.release.json ${WORKDIR}/BuildOutputs/Distribution.release.json

if [ "$build_docker" == "yes" ]; then

	echo "Moving SDK files to Docker Build Directory"
 	mv  ${YOCTO_DIR}/build/deploy-ti/sdk/arago-2023.10-toolchain-2023.10.sh ${WORKDIR}/../Utilities/OpenViewPro_SDK/toolchain.sh

	DOCKER_NAME=openpv/openviewpro_sdk_4_0:${bsp_version_info}
	
	echo Building ${DOCKER_NAME}
	cd ${WORKDIR}/../Utilities/OpenViewPro_SDK
	docker build -t ${DOCKER_NAME} .
	
	DOCKER_QT_NAME=openpv/openviewpro_qt_creator_4_0:${bsp_version_info}
	
	echo Building ${DOCKER_QT_NAME}
	cd ${WORKDIR}/../Utilities/OpenViewPro_SDK_QT_Creator
	chmod +x entrypoint.sh
	docker build  --build-arg from_name=${DOCKER_NAME}  -t ${DOCKER_QT_NAME} .
	
fi

cd ${cur_dir}