# syntax=docker/dockerfile:1
# Reproducible x86_64 Linux build environment for Phloreto.
#
# Includes Flutter, the Linux desktop toolchain, appimagetool, mksquashfs and
# file, plus linuxdeploy and the GTK plugin for
# `tool/release/linux/build_appimage.sh`.
#
# Ubuntu 22.04 gives a glibc 2.35 baseline, which runs on Debian 12+,
# Ubuntu 22.04+, Mint 21+, Fedora 36+ and current Arch/openSUSE. Do not switch
# this to a newer base without checking the supported-distro list.
#
# Build and run it through tool/release/linux/build_signed_appimage.sh, or
# manually:
#
#   docker build --platform linux/amd64 -t phloreto-linux-build:22.04 \
#     -f tool/release/linux/Dockerfile tool/release/linux
#   docker run --rm --platform linux/amd64 -v "$PWD:/work" -w /work \
#     phloreto-linux-build:22.04 --bundle-gtk

FROM ubuntu:22.04

ARG FLUTTER_VERSION=3.47.9
ARG APPIMAGETOOL_VERSION=1.9.1
ARG LINUXDEPLOY_VERSION=1-alpha-20251107-1
ARG LINUXDEPLOY_PLUGIN_GTK_COMMIT=7a3fbc31a9e5075073ff8790f26effbac5f84453

ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/opt/flutter/bin:${PATH}"
ENV PUB_CACHE=/tmp/pub-cache
# AppImage tools extract themselves; no FUSE is required inside the container.
ENV APPIMAGE_EXTRACT_AND_RUN=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        unzip \
        xz-utils \
        zip \
        clang \
        g++ \
        cmake \
        ninja-build \
        pkg-config \
        libgtk-3-dev \
        libblkid-dev \
        liblzma-dev \
        libstdc++-12-dev \
        file \
        squashfs-tools \
        patchelf \
        gnupg \
        librsvg2-dev \
        libgirepository1.0-dev \
        libglib2.0-bin \
        libgdk-pixbuf-2.0-0 \
        dpkg-dev \
        desktop-file-utils \
        shared-mime-info \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL --retry 3 \
        "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
        -o /tmp/flutter.tar.xz \
    && tar -xJf /tmp/flutter.tar.xz -C /opt \
    && rm /tmp/flutter.tar.xz \
    && git config --system --add safe.directory /opt/flutter \
    && flutter config --no-analytics \
    && flutter precache --linux \
    && chmod -R a+rwX /opt/flutter

RUN curl -fsSL --retry 3 \
        "https://github.com/AppImage/appimagetool/releases/download/${APPIMAGETOOL_VERSION}/appimagetool-x86_64.AppImage" \
        -o /usr/local/bin/appimagetool \
    && chmod 0755 /usr/local/bin/appimagetool

RUN curl -fsSL --retry 3 \
        "https://github.com/linuxdeploy/linuxdeploy/releases/download/${LINUXDEPLOY_VERSION}/linuxdeploy-x86_64.AppImage" \
        -o /usr/local/bin/linuxdeploy \
    && chmod 0755 /usr/local/bin/linuxdeploy \
    && curl -fsSL --retry 3 \
        "https://raw.githubusercontent.com/linuxdeploy/linuxdeploy-plugin-gtk/${LINUXDEPLOY_PLUGIN_GTK_COMMIT}/linuxdeploy-plugin-gtk.sh" \
        -o /usr/local/bin/linuxdeploy-plugin-gtk \
    && chmod 0755 /usr/local/bin/linuxdeploy-plugin-gtk \
    && ln -s /usr/local/bin/linuxdeploy-plugin-gtk /usr/local/bin/linuxdeploy-plugin-gtk.sh

WORKDIR /work

ENTRYPOINT ["/work/tool/release/linux/build_appimage.sh"]
