FROM openpv/openviewpro_base_4_0:latest AS build

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-c"]

RUN apt-get update --fix-missing
RUN apt-get -y install gawk wget git-core python3 xz-utils

# Install the Toolchain
WORKDIR /root
COPY toolchain.sh /root/toolchain.sh
RUN mkdir -p /root/sdk
RUN chmod +x toolchain.sh
RUN ./toolchain.sh -y -d /root/sdk
RUN rm -f toolchain.sh

# Setup Environment - Disabled
#RUN echo 'source /root/sdk/environment-setup-cortexa7t2hf-neon-vfpv4-ostl-linux-gnueabi' > /etc/profile.d/sdk.sh
#ADD bash.sh /etc/bash.bashrc

# Set up sshd
#RUN echo 'PermitRootLogin yes' > /etc/ssh/sshd_config.d/permitroot.conf
#RUN echo 'PermitEmptyPasswords yes' >> /etc/ssh/sshd_config.d/permitroot.conf
#RUN passwd -d root
#EXPOSE 22

#ENTRYPOINT service ssh start && bash -l

FROM openpv/openview_base_4_0

ENV DEBIAN_FRONTEND=noninteractive

COPY --from=build /root/sdk /root/sdk

RUN \
    apt-get update --fix-missing && \
    apt-get install -y --no-install-recommends \
        gawk \
        wget \
        git-core \
        libzmq3-dev \
        cmake \
        ninja-build \
        gdb \
        rsync \
        openssh-server \
        autoconf \
        automake \
        libtool \
        g++ \
        libzmq3-dev \
        make \
        ca-certificates && \
    apt-get clean -y && \
    rm -rf /var/lib/apt/lists/*;
