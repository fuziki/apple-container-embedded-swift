# Embedded Swift dev container for Raspberry Pi Pico (RP2040).
# Self-contained: Swift nightly + Pico SDK + ARM GCC + cmake/ninja + sshd.
# The host installs none of this. VS Code connects in via Remote-SSH and runs
# everything (editor server, sourcekit-lsp, cmake, swiftc) INSIDE this container.
#
# Base must be a nightly / Development Snapshot toolchain: Embedded Swift is not
# in release toolchains. (If nightly-noble is unavailable, nightly-jammy works.)
FROM swiftlang/swift:nightly-noble

RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        ninja-build \
        python3 \
        python3-pip \
        build-essential \
        gcc-arm-none-eabi \
        libnewlib-arm-none-eabi \
        libstdc++-arm-none-eabi-newlib \
        openssh-server \
        curl wget ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# swift-embedded-examples / pico integration needs CMake >= 3.29; install current.
RUN pip3 install --break-system-packages cmake

# Pico SDK baked into the IMAGE (not the mounted repo) so the host stays clean.
# Pinned to a release tag — bump deliberately, not on every image rebuild.
ARG PICO_SDK_TAG=2.1.0
RUN git clone --depth 1 --branch ${PICO_SDK_TAG} https://github.com/raspberrypi/pico-sdk.git /opt/pico-sdk \
    && cd /opt/pico-sdk && git submodule update --init
ENV PICO_SDK_PATH=/opt/pico-sdk
RUN echo "PICO_SDK_PATH=/opt/pico-sdk" >> /etc/environment

# --- SSH server for VS Code Remote-SSH ---
# We connect with:  ProxyCommand container exec -i <name> /usr/sbin/sshd -i
# i.e. sshd in inetd mode over the exec pipe — no TCP port, no container IP needed.
# Root login by key only (matches the mount's root-owned files; avoids uid mismatch).
RUN mkdir -p /var/run/sshd /root/.ssh \
    && chmod 700 /root/.ssh \
    && ssh-keygen -A \
    && printf '%s\n' \
        'PermitRootLogin prohibit-password' \
        'PubkeyAuthentication yes' \
        'PasswordAuthentication no' \
        'AuthorizedKeysFile .ssh/authorized_keys' \
        'Subsystem sftp /usr/lib/openssh/sftp-server' \
        > /etc/ssh/sshd_config.d/pico-dev.conf

WORKDIR /work
