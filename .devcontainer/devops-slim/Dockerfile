# syntax=docker/dockerfile:1.15.1

# devcontainer with minimal setup

FROM ubuntu:noble

# disable interactive dialogue
ENV DEBIAN_FRONTEND="noninteractive"

ARG DEVCONTAINER_HOME="/root"
ENV DEVCONTAINER_HOME="${DEVCONTAINER_HOME}"
ENV BIN_DIR="${DEVCONTAINER_HOME}/.local/bin"
ENV PATH="${BIN_DIR}:${PATH}"
ENV SHELL="/bin/bash"

# Setups:
RUN \
  mkdir -p "${BIN_DIR}" \
  # setup --mount=type=cache option to cache apt packages
  # refs: https://docs.docker.com/reference/dockerfile/#run---mounttypecache
  && rm -f /etc/apt/apt.conf.d/docker-clean \
  && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache

SHELL ["/bin/bash", "-Eeuo", "pipefail", "-c"]

# apt-get: pre-requisites and dev-dependencies
# hadolint ignore=DL3008
RUN \
  --mount=type=cache,target=/var/cache/apt,sharing=locked,id=apt-cache \
  --mount=type=cache,target=/var/lib/apt,sharing=locked,id=apt-lib \
  apt-get update -y \
  && apt-get install -y --no-install-recommends \
  bash \
  zsh \
  # gcc, g++, etc.
  build-essential \
  # update-ca-certificates
  ca-certificates \
  # apt, apt-sortpkgs, apt-ftparchive, apt-extracttemplates, etc.
  apt-utils \
  apt-transport-https \
  # add-apt-repository, etc.
  software-properties-common \
  # service, invoke-rc.d, update-rc.d, etc.
  init-system-helpers \
  # ssh, ssh-keygen, scp, sftp, etc.
  openssh-client \
  # cmake, cpack, ctest, etc.
  cmake \
  # python(system)
  python3 \
  python3-dev \
  # gpg
  gnupg1 \
  # gpg2
  gnupg2 \
  # locale-gen, update-locale, validlocale, etc.
  locales \
  vim \
  rsync \
  curl \
  wget

WORKDIR "${DEVCONTAINER_HOME}"

RUN \
  # Setup locale
  locale-gen en_US.UTF-8 \
  # Cleanup: apt
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  # Cleanup: tempdir
  && rm -rf /tempdir
