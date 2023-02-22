#!/bin/bash

# Dependencies sourced from https://wiki.st.com/stm32mpu-ecosystem-v3/wiki/Install_the_SDK
apt-get update --fix-missing
apt-get -y install gawk wget git-core 

# Support for Proto and ZMQ for C++ Ahsoka.a
apt update --fix-missing
apt-get -y install libzmq3-dev 

# Needed for remote access
apt-get -y install cmake ninja-build gdb rsync openssh-server --fix-missing

# Support for Proto and ZMQ for C++ Ahsoka.a
apt install -y autoconf automake libtool g++ 
apt-get -y install libzmq3-dev

# Install the Toolchain
cd ~
mkdir -p /opt/ahsoka/sdk
$1 -y -d /opt/ahsoka/sdk

# Compile ProtoBuf Tools
git clone --recursive https://github.com/protocolbuffers/protobuf.git
cd ~/protobuf
git checkout v3.13.0 && git checkout -b release/v3.13.0
./autogen.sh
./configure
make -j 8
make install
ldconfig

#Remove Proto Code
cd ~
rm -rf ~/protobuf

#allows qt creator to identify kit components
source /opt/ahsoka/sdk/environment-setup-cortexa7t2hf-neon-vfpv4-ostl-linux-gnueabi
echo "Install Complete"