#!/usr/bin/bash
current_directory=$(pwd)
# TODO: Check running directory.  Must be OpenView.OpenSTLinux

major_version="2"

# Run versioning
# Get branch name from git if not detached head
git_branch=$(git branch --show-current)
if [ -z $git_branch ]
then
    # Get branch name from pipeline variable if detached head
    git_branch=$BUILD_SOURCEBRANCHNAME
fi
git_date_local=$(git log -1 --pretty=%ad --date=local)
git_date_isostrict=$(git log -1 --pretty=%ad --date=iso-strict | tr -d :)
git_date_isostrict=${git_date_isostrict::-5}
git_hash=$(git log -1 --pretty=%H)
git_short_hash=$(git log -1 --pretty=%h)

echo git_branch = $git_branch
echo git_date = $git_date_isostrict
echo git_hash = $git_hash
echo git_short_hash = $git_short_hash

bsp_version_path="layers/meta-st/meta-hlio-rcd/recipes-hlio/bsp-info/files/bsp-version"
bsp_version_info=$major_version.$git_date_isostrict.$git_branch.$git_short_hash
echo $bsp_version_info > $bsp_version_path
echo
cat $bsp_version_path
echo

bsp_description_path="layers/meta-st/meta-hlio-rcd/recipes-hlio/bsp-info/files/bsp-description"

echo "OpenPV Linux" > $bsp_description_path
echo "Branch: "$git_branch >> $bsp_description_path
echo "Date: "$git_date_local >> $bsp_description_path
echo "Hash: "$git_hash >> $bsp_description_path
echo "Submodules:" >> $bsp_description_path
git submodule status >> $bsp_description_path

cat $bsp_description_path
echo

# Run bitbake and populate sdk
# Note: envsetup.sh moves into "build" directory, must move back on completion
DISTRO=hlio-rcd MACHINE=stm32mp1-hlio-rcd EULA_stm32mp1hliorcd=1 source layers/meta-st/scripts/envsetup.sh
bitbake hlio-image-rcd-base
bitbake -c populate_sdk hlio-image-rcd-base
cd $current_directory

# Run packaging
# Collect the image
echo Packaging the image:
working_directory=$current_directory/image
echo $working_directory
rm -rf $working_directory
mkdir $working_directory

cd ./build-hliorcd-stm32mp1-hlio-rcd/tmp-glibc/deploy/images/stm32mp1-hlio-rcd/
cp ./flashlayout_hlio-image-rcd-base/trusted/FlashLayout_emmc_stm32mp157a-right_cost_display-mx-trusted.tsv $working_directory
cp -R ./arm-trusted-firmware/ $working_directory
cp -R ./fip/ $working_directory
cp ./st-image-bootfs-hlio-rcd-stm32mp1-hlio-rcd.ext4 $working_directory
cp ./hlio-image-rcd-base-hlio-rcd-stm32mp1-hlio-rcd.ext4 $working_directory
cp ./hlio-image-rcd-empty-hlio-rcd-stm32mp1-hlio-rcd.ext4 $working_directory
cp $current_directory/flash.sh $working_directory
cd $working_directory

# Zip the image
rm -f ../image.*.zip
zip -r ../image.zip *
cd $current_directory
rm -rf $working_directory

# Zip the sdk
echo
echo Packaging the sdk:
rm -f sdk.*.zip
cp InstallQtToolchain.sh build-hliorcd-stm32mp1-hlio-rcd/tmp-glibc/deploy/sdk/.
zip -j sdk.zip build-hliorcd-stm32mp1-hlio-rcd/tmp-glibc/deploy/sdk/*

# Move to output for Spark Upload
mkdir output
mv image.zip ./output/image.$bsp_version_info.zip
mv sdk.zip ./output/sdk.$bsp_version_info.zip

# Run upload to spark
cp OpenViewLinux.release.json ./output/.
echo Uploading release $bsp_version_info to Spark
/home/azureuser/Ahsoka.CommandLine --UploadToSpark ./output sparkserviceprod.azurewebsites.net build@enovationcontrols.com c3156bfd-0e84-422b-b978-ad137168adf9 $bsp_version_info
rm -rf output
