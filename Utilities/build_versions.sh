#!/usr/bin/bash
major_version=$1
bsp_version_path=$2
bsp_description_path=$3
bsp_name=$4

echo $bsp_version_path 
echo $bsp_description_path 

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

bsp_version_info=$major_version.$git_date_isostrict.$bsp_name.$git_short_hash
echo $bsp_version_info 
echo $bsp_version_info > $bsp_version_path
echo
cat $bsp_version_path
echo

echo "OpenPV Linux" > $bsp_description_path
echo "Branch: "$git_branch >> $bsp_description_path
echo "Date: "$git_date_local >> $bsp_description_path
echo "Hash: "$git_hash >> $bsp_description_path
echo "Submodules:" >> $bsp_description_path
git submodule status >> $bsp_description_path

cat $bsp_description_path
echo

export BSP_VERSION=$bsp_version_info 
echo "##vso[task.setvariable variable=BSP_VERSION]$BSP_VERSION"
echo "##vso[build.updatebuildnumber]$BSP_VERSION"

