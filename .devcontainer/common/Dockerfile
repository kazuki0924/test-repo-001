# syntax=docker/dockerfile:1.15.1
# Use the latest Dockerfile frontend to enable features like "--mount"
# refs:
#  - docker/dockerfile
#    - https://hub.docker.com/r/docker/dockerfile

# Dockerfile for devcontainer

# refs:
# - Docker docs: https://docs.docker.com/
#   - Dockerfile reference: https://docs.docker.com/reference/dockerfile/
#   - Building best practices: https://docs.docker.com/build/building/best-practices/
# - hadolint: https://github.com/hadolint/hadolint
# - Devcontainer docs: https://containers.dev/
#   - Specs: https://containers.dev/implementors/json_reference/
# - VSCode docs:
#   - Devcontainers: https://code.visualstudio.com/docs/devcontainers/containers
#   - Advanced container configuration: https://code.visualstudio.com/remote/advancedcontainers/overview
# - Official devcontainer images:
#   - images/src/universal/.devcontainer/Dockerfile
#     - https://github.com/devcontainers/images/blob/main/src/universal/.devcontainer/Dockerfile
# - features:
#   - features/src/common-utils:
#     - https://github.com/devcontainers/features/tree/main/src/common-utils

# NOTE:
# - There's limit in number of layers available in a single Dockerfile in Rancher Desktop etc., thus try to minimize the number of layers by combining commands where possible

# Tips & Tricks:
# - Build locally first: If you're getting errors starting the devcontainer, try building it locally first
#   - This can help you identify issues with the Dockerfile and compose file and not the devcontainer.json
#   - This way's logs are generally more readable and have better and faster feedback loops

# Recommended Ubuntu versions to use:
# - Major versions: 1 major version behind the latest LTS
FROM ubuntu:questing-20251217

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

# hadolint ignore=DL4006,DL3008
RUN \
  --mount=type=cache,target=/var/cache/apt,sharing=locked,id=apt-cache \
  --mount=type=cache,target=/var/lib/apt,sharing=locked,id=apt-lib \
  apt-get update -y \
  && apt-get upgrade -y \
  && apt-get install -y --no-install-recommends \
  unminimize \
  # restore man
  # NOTE: This command always returns non-zero. Thus, run this before setting -e etc.
  && yes | unminimize 2>&1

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
  lzip \
  # zip, zipnote, etc.
  zip \
  # unzip, zipgrep, etc.
  unzip \
  bzip2 \
  # xz, unxz, etc.
  xz-utils \
  # dirmngr, etc.
  dirmngr \
  # tc, ip, etc.
  iproute2 \
  # ifconfig, netstat, route, iptunnel, etc.
  net-tools \
  # dig, nslookup, nsupdate, etc.
  dnsutils \
  # ps, kill, top, free, vmstat etc.
  procps \
  lsof \
  htop \
  # pstree, killall, etc.
  psmisc \
  # lsb_release
  lsb-release \
  dialog \
  # locale-gen, update-locale, validlocale, etc.
  locales \
  ncdu \
  # strace, etc.
  strace \
  # less, lesspipe, etc.
  less \
  tree \
  sudo \
  original-awk \
  gawk \
  mawk \
  vim \
  # rsync, rrsync, rsync-ssl, etc.
  rsync \
  curl \
  wget \
  # build dependencies required by kcov, pyenv, etc.
  binutils \
  binutils-gold \
  binutils-dev \
  libbz2-dev \
  libcurl4-openssl-dev \
  libdw-dev \
  libffi-dev \
  libgssapi-krb5-2 \
  libiberty-dev \
  libicu[0-9][0-9] \
  libkrb5-3 \
  liblttng-ust[0-9] \
  liblzma-dev \
  libncurses-dev \
  libreadline-dev \
  libsqlite3-dev \
  libssl-dev \
  libssl3t64 \
  llvm \
  tk-dev \
  zlib1g-dev \
  zlib1g-dev \
  # protoc
  protobuf-compiler \
  # man
  manpages \
  manpages-dev \
  man-db \
  groff \
  busybox \
  # supervisord, etc.
  supervisor \
  hstr

# utilities:
ARG GIT_VERSION
ARG MAKE_VERSION
ARG PANDOC_VERSION
ARG JQ_VERSION
ARG YQ_VERSION
ARG FD_VERSION
ARG RIPGREP_VERSION
ARG SLSA_VERIFIER_VERSION
ARG COSIGN_VERSION
ARG SOPS_VERSION
ARG AWS_CLI_VERSION
ARG GH_VERSION
WORKDIR /tempdir
# hadolint ignore=DL3009
RUN \
  # git
  # https://git-scm.com/
  # hadolint ignore=DL3009
  --mount=type=cache,target=/var/cache/apt,sharing=locked,id=apt-cache \
  --mount=type=cache,target=/var/lib/apt,sharing=locked,id=apt-lib \
  add-apt-repository ppa:git-core/ppa \
  && apt-get update -y \
  && apt-get install -y --no-install-recommends git="1:${GIT_VERSION}*" \
  # make
  # https://www.gnu.org/software/make/
  && RELEASE_FILE_NAME_WO_EXTENSION="make-${MAKE_VERSION}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://ftp.gnu.org/gnu/make/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && "./${RELEASE_FILE_NAME_WO_EXTENSION}/configure" --disable-dependency-tracking \
  && make \
  && make install \
  # pandoc
  # https://github.com/jgm/pandoc
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="pandoc-${PANDOC_VERSION}-1-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.deb" \
  && wget --progress=dot:giga "https://github.com/jgm/pandoc/releases/download/${PANDOC_VERSION}/${RELEASE_FILE_NAME}" \
  && dpkg -i "${RELEASE_FILE_NAME}" \
  # jq
  # https://github.com/jqlang/jq
  && BINARY_NAME="jq" \
  && REPOSITORY_NAME="jqlang/jq" \
  && TAG_NAME="${BINARY_NAME}-${JQ_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # yq
  # https://github.com/mikefarah/yq
  && BINARY_NAME="yq" \
  && REPOSITORY_NAME="mikefarah/yq" \
  && TAG_NAME="v${YQ_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME_WO_EXTENSION}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # fd
  # https://github.com/sharkdp/fd
  && BINARY_NAME="fd" \
  && REPOSITORY_NAME="sharkdp/fd" \
  && TAG_NAME="v${FD_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-musl_${FD_VERSION}_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.deb" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && dpkg -i "${RELEASE_FILE_NAME}" \
  # ripgrep(rg)
  # https://github.com/BurntSushi/ripgrep
  && BINARY_NAME="rg" \
  && REPOSITORY_NAME="BurntSushi/ripgrep" \
  && TAG_NAME="${RIPGREP_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "arm64" ]]; then \
  RELEASE_FILE_NAME_WO_EXTENSION="ripgrep-${RIPGREP_VERSION}-aarch64-unknown-linux-gnu"; \
  elif [[ "${TARGETARCH}" == "amd64" ]]; then \
  RELEASE_FILE_NAME_WO_EXTENSION="ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-musl"; \
  fi \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME_WO_EXTENSION}/${BINARY_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # slsa-verifier
  # https://github.com/slsa-framework
  && BINARY_NAME="slsa-verifier" \
  && SLSA_VERIFIER_STABLE_VERSION="2.7.0" \
  && STABLE_BINARY_NAME="slsa-verifier@stable" \
  && REPOSITORY_NAME="slsa-framework/slsa-verifier" \
  && TAG_NAME="v${SLSA_VERIFIER_VERSION}" \
  && STABLE_TAG_NAME="v${SLSA_VERIFIER_STABLE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://raw.githubusercontent.com/${REPOSITORY_NAME}/main/SHA256SUM.md" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/${RELEASE_FILE_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/${RELEASE_FILE_NAME}.intoto.jsonl" \
  && grep "v${SLSA_VERIFIER_STABLE_VERSION}" -A7 SHA256SUM.md | sha256sum -c --strict --ignore-missing \
  && cp -v "${RELEASE_FILE_NAME}" "${STABLE_BINARY_NAME}" \
  && chmod +x "${STABLE_BINARY_NAME}" \
  && "./${STABLE_BINARY_NAME}" verify-artifact "${RELEASE_FILE_NAME}" \
  --provenance-path "${RELEASE_FILE_NAME}.intoto.jsonl" \
  --source-uri "github.com/${REPOSITORY_NAME}" \
  --source-tag "${STABLE_TAG_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}.intoto.jsonl" \
  && "./${STABLE_BINARY_NAME}" verify-artifact "${RELEASE_FILE_NAME}" \
  --provenance-path "${RELEASE_FILE_NAME}.intoto.jsonl" \
  --source-uri "github.com/${REPOSITORY_NAME}" \
  --source-tag "${TAG_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # cosign
  # https://github.com/sigstore/cosign
  && BINARY_NAME="cosign" \
  && COSIGN_STABLE_VERSION="2.5.0" \
  && STABLE_BINARY_NAME="cosign@stable" \
  && REPOSITORY_NAME="sigstore/cosign" \
  && TAG_NAME="v${COSIGN_VERSION}" \
  && STABLE_TAG_NAME="v${COSIGN_STABLE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/${RELEASE_FILE_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/${RELEASE_FILE_NAME}-keyless.pem" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/${RELEASE_FILE_NAME}-keyless.sig" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${STABLE_TAG_NAME}/cosign_checksums.txt" \
  && sha256sum -c --strict cosign_checksums.txt --ignore-missing \
  && base64 -d "${RELEASE_FILE_NAME}-keyless.pem" > cosign-release.pem.decoded \
  && base64 -d "${RELEASE_FILE_NAME}-keyless.sig" > cosign-release.sig.decoded \
  && cp -v "${RELEASE_FILE_NAME}" "${STABLE_BINARY_NAME}" \
  && chmod +x "${STABLE_BINARY_NAME}" \
  && "./${STABLE_BINARY_NAME}" verify-blob "${RELEASE_FILE_NAME}" \
  --certificate cosign-release.pem.decoded \
  --signature cosign-release.sig.decoded \
  --certificate-identity keyless@projectsigstore.iam.gserviceaccount.com \
  --certificate-oidc-issuer https://accounts.google.com \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}-keyless.pem" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}-keyless.sig" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/cosign_checksums.txt" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/cosign_checksums.txt-keyless.pem" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/cosign_checksums.txt-keyless.sig" \
  && sha256sum -c --strict cosign_checksums.txt --ignore-missing \
  && base64 -d "${RELEASE_FILE_NAME}-keyless.pem" > cosign-release.pem.decoded \
  && base64 -d "${RELEASE_FILE_NAME}-keyless.sig" > cosign-release.sig.decoded \
  && "./${STABLE_BINARY_NAME}" verify-blob "${RELEASE_FILE_NAME}" \
  --certificate cosign-release.pem.decoded \
  --signature cosign-release.sig.decoded \
  --certificate-identity keyless@projectsigstore.iam.gserviceaccount.com \
  --certificate-oidc-issuer https://accounts.google.com \
  && base64 -d "cosign_checksums.txt-keyless.pem" > cosign-release.pem.decoded \
  && base64 -d "cosign_checksums.txt-keyless.sig" > cosign-release.sig.decoded \
  && "./${STABLE_BINARY_NAME}" verify-blob cosign_checksums.txt \
  --certificate cosign-release.pem.decoded \
  --signature cosign-release.sig.decoded \
  --certificate-identity keyless@projectsigstore.iam.gserviceaccount.com \
  --certificate-oidc-issuer https://accounts.google.com \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # sops
  # https://github.com/getsops/sops
  && BINARY_NAME="sops" \
  && REPOSITORY_NAME="getsops/sops" \
  && TAG_NAME="v${SOPS_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-${TAG_NAME}.linux.${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${BINARY_NAME}-${TAG_NAME}.checksums.txt" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${BINARY_NAME}-${TAG_NAME}.checksums.pem" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${BINARY_NAME}-${TAG_NAME}.checksums.sig" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${BINARY_NAME}-${TAG_NAME}.intoto.jsonl" \
  && cosign verify-blob "${BINARY_NAME}-${TAG_NAME}.checksums.txt" \
  --certificate "${BINARY_NAME}-${TAG_NAME}.checksums.pem" \
  --signature "${BINARY_NAME}-${TAG_NAME}.checksums.sig" \
  --certificate-identity-regexp https://github.com/getsops \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  && sha256sum -c --strict "${BINARY_NAME}-${TAG_NAME}.checksums.txt" --ignore-missing \
  && slsa-verifier verify-artifact "${RELEASE_FILE_NAME}" \
  --provenance-path "${BINARY_NAME}-${TAG_NAME}.intoto.jsonl" \
  --source-uri "github.com/${REPOSITORY_NAME}" \
  --source-tag "${TAG_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # aws cli
  # https://github.com/aws/aws-cli/tree/v2
  && RELEASE_FILE_NAME_WO_EXTENSION="awscli-exe-linux-$(uname -m)-${AWS_CLI_VERSION}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.zip" \
  && wget --progress=dot:giga "https://awscli.amazonaws.com/${RELEASE_FILE_NAME}" \
  && unzip "${RELEASE_FILE_NAME}" \
  && ./aws/install \
  # gh
  # https://github.com/cli/cli
  && BINARY_NAME="gh" \
  && REPOSITORY_NAME="cli/cli" \
  && TAG_NAME="v${GH_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="gh_${GH_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME_WO_EXTENSION}/bin/${BINARY_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# ai:
ARG CLAUDE_CODE_VERSION
WORKDIR /tempdir
RUN \
  # claude-code
  # https://code.claude.com/docs/en/setup
  curl -fsSL https://claude.ai/install.sh | bash -s "${CLAUDE_CODE_VERSION}" \
  && rm -rf /tempdir/*

# shell, Dockerfile:
ARG SHFMT_VERSION
ARG SHELLCHECK_VERSION
ARG BATS_VERSION
ARG BATS_SUPPORT_VERSION
ARG BATS_ASSERT_VERSION
ARG BATS_FILE_VERSION
ARG BATS_MOCK_VERSION
ARG KCOV_VERSION
ARG HADOLINT_VERSION
ENV BATS_LIB_PATH="${DEVCONTAINER_HOME}/.local/lib/bats"
WORKDIR /tempdir
RUN \
  # shfmt
  # https://github.com/mvdan/sh
  BINARY_NAME="shfmt" \
  && REPOSITORY_NAME="mvdan/sh" \
  && TAG_NAME="v${SHFMT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}_${TAG_NAME}_linux_${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # shellcheck
  # https://github.com/koalaman/shellcheck
  && BINARY_NAME="shellcheck" \
  && REPOSITORY_NAME="koalaman/shellcheck" \
  && TAG_NAME="v${SHELLCHECK_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; elif [[ "${TARGETARCH}" == "arm64" ]]; then TARGETARCH="aarch64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TAG_NAME}.linux.${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.xz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -Jxvf "${RELEASE_FILE_NAME}" \
  && mv -v "shellcheck-v${SHELLCHECK_VERSION}/shellcheck" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # bats
  # https://github.com/bats-core/bats-core
  && git clone --depth 1 --single-branch --branch "v${BATS_VERSION}" https://github.com/bats-core/bats-core \
  && ./bats-core/install.sh /usr/local \
  # refs: https://bats-core.readthedocs.io/en/stable/writing-tests.html#bats-load-library-load-system-wide-libraries
  # bats-support
  # https://github.com/bats-core/bats-support
  && git clone --depth 1 --single-branch --branch "v${BATS_SUPPORT_VERSION}" https://github.com/bats-core/bats-support "${BATS_LIB_PATH}/bats-support" \
  # bats-assert
  # https://github.com/bats-core/bats-assert
  && git clone --depth 1 --single-branch --branch "v${BATS_ASSERT_VERSION}" https://github.com/bats-core/bats-assert "${BATS_LIB_PATH}/bats-assert" \
  # bats-file
  # https://github.com/bats-core/bats-file
  && git clone --depth 1 --single-branch --branch "v${BATS_FILE_VERSION}" https://github.com/bats-core/bats-file "${BATS_LIB_PATH}/bats-file" \
  # bats-mock
  # https://github.com/jasonkarns/bats-mock
  && git clone --depth 1 --single-branch --branch "v${BATS_MOCK_VERSION}" https://github.com/jasonkarns/bats-mock "${BATS_LIB_PATH}/bats-mock" \
  # kcov
  # https://github.com/SimonKagstrom/kcov
  && git clone --depth 1 --single-branch --branch "v${KCOV_VERSION}" https://github.com/SimonKagstrom/kcov \
  && mkdir -p kcov/build \
  && cmake -S kcov -B kcov/build \
  && make -C kcov/build \
  && install --verbose --mode=0755 kcov/build/src/kcov "${BIN_DIR}" \
  # hadolint
  # https://github.com/hadolint/hadolint
  && BINARY_NAME="hadolint" \
  && REPOSITORY_NAME="hadolint/hadolint" \
  && TAG_NAME="v${HADOLINT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; fi \
  && RELEASE_FILE_NAME="${BINARY_NAME}-Linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# node:
ARG NODE_VERSION
ARG NPM_VERSION
ARG PNPM_VERSION
WORKDIR /tempdir
RUN \
  # node
  # https://nodejs.org/
  BINARY_NAME="node" \
  && TAG_NAME="v${NODE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TAG_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.xz" \
  && wget --progress=dot:giga "https://nodejs.org/dist/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -Jxvf "${RELEASE_FILE_NAME}" \
  && chmod -R 0755 "${RELEASE_FILE_NAME_WO_EXTENSION}" \
  && cp -vR "${RELEASE_FILE_NAME_WO_EXTENSION}/"{bin,lib,include,share} /usr/local/ \
  && npm install --global \
  # pnpm
  # https://github.com/pnpm/pnpm
  "pnpm@${PNPM_VERSION}" \
  && rm -rf /tempdir/*

# npm:
ARG BIOME_VERSION
ARG ESLINT_VERSION
ARG ESLINT_PLUGIN_YML_VERSION
ARG PRETTIER_VERSION
ARG PRETTIER_PLUGIN_GO_TEMPLATE_VERSION
ARG MARKDOWNLINT_CLI2_VERSION
ARG CSPELL_VERSION
ARG TEXTLINT_VERSION
ARG TEXTLINT_FILTER_RULE_COMMENTS_VERSION
ARG TEXTLINT_RULE_PRESET_BENGO4_VERSION
ARG ALEX_VERSION
ARG WRITE_GOOD_VERSION
ARG COMMITLINT_VERSION
ARG COMMITLINT_CONFIG_CONVENTIONAL_VERSION
ARG DEVCONTAINERS_CLI_VERSION
ENV PNPM_HOME="${DEVCONTAINER_HOME}/.local/share/pnpm"
ENV PATH="${PNPM_HOME}:${PATH}"
WORKDIR /tempdir
# hadolint ignore=DL3003,SC1091
RUN \
  pnpm add --global \
  # npm
  # https://github.com/npm/cli
  "npm@${NPM_VERSION}" \
  # biome
  # https://github.com/biomejs/biome
  "@biomejs/biome@${BIOME_VERSION}" \
  # eslint
  # https://github.com/eslint/eslint
  "eslint@${ESLINT_VERSION}" \
  # eslint-plugin-yml
  # https://github.com/ota-meshi/eslint-plugin-yml
  "eslint-plugin-yml@${ESLINT_PLUGIN_YML_VERSION}" \
  # prettier
  # https://github.com/prettier/prettier
  "prettier@${PRETTIER_VERSION}" \
  # prettier-plugin-go-template
  # https://github.com/NiklasPor/prettier-plugin-go-template
  "prettier-plugin-go-template@${PRETTIER_PLUGIN_GO_TEMPLATE_VERSION}" \
  # markdownlint-cli2
  # https://github.com/DavidAnson/markdownlint-cli2
  "markdownlint-cli2@${MARKDOWNLINT_CLI2_VERSION}" \
  # cspell
  # https://github.com/streetsidesoftware/cspell
  "cspell@${CSPELL_VERSION}" \
  # textlint
  # https://github.com/textlint/textlint
  "textlint@${TEXTLINT_VERSION}" \
  # textlint-filter-rule-comments \
  # https://github.com/textlint/textlint-filter-rule-comments
  "textlint-filter-rule-comments@${TEXTLINT_FILTER_RULE_COMMENTS_VERSION}" \
  # textlint-rule-preset-bengo4
  # https://github.com/bengo4/textlint-rule-preset-bengo4
  "textlint-rule-preset-bengo4@${TEXTLINT_RULE_PRESET_BENGO4_VERSION}" \
  # alex
  # https://github.com/get-alex/alex
  "alex@${ALEX_VERSION}" \
  # write-good
  # https://github.com/btford/write-good
  "write-good@${WRITE_GOOD_VERSION}" \
  # commitlint
  # commitlint-config-conventional
  # https://github.com/conventional-changelog/commitlint
  "@commitlint/cli@${COMMITLINT_VERSION}" \
  "@commitlint/config-conventional@${COMMITLINT_CONFIG_CONVENTIONAL_VERSION}" \
  # @devcontainers/cli
  # https://github.com/devcontainers/cli
  "@devcontainers/cli@${DEVCONTAINERS_CLI_VERSION}"

# python:
ARG PYENV_INSTALL_VERSION
ARG PYTHON_VERSION
ARG PYTHON_SETUP_TOOLS_VERSION
ARG WHEEL_VERSION
ARG ARGCOMPLETE_VERSION
ENV PYENV_ROOT="${DEVCONTAINER_HOME}/.pyenv"
ENV PATH="${PYENV_ROOT}/shims:${PYENV_ROOT}/bin:${PATH}"
WORKDIR "${PYENV_ROOT}"
RUN \
  # pyenv
  # https://github.com/pyenv/pyenv
  git clone --depth 1 --single-branch --branch "v${PYENV_INSTALL_VERSION}" https://github.com/pyenv/pyenv "${PYENV_ROOT}" \
  && src/configure \
  && make -C src \
  # python
  # https://www.python.org/
  && pyenv install "${PYTHON_VERSION}" \
  && pyenv global "${PYTHON_VERSION}" \
  && pyenv rehash \
  && eval "$(pyenv init -)" \
  && pip install --no-cache-dir \
  # python-setup-tools
  # https://github.com/pypa/setuptools
  setuptools=="${PYTHON_SETUP_TOOLS_VERSION}" \
  # wheel
  # https://github.com/pypa/wheel
  wheel=="${WHEEL_VERSION}" \
  # argcomplete
  # https://github.com/kislyuk/argcomplete
  argcomplete=="${ARGCOMPLETE_VERSION}"

# uv:
ARG UV_VERSION
ARG PIP_VERSION
ARG PYTEST_VERSION
ARG RUFF_VERSION
ARG PYLINT_VERSION
ARG MYPY_VERSION
ARG PYRIGHT_VERSION
ARG CHECK_JSONSCHEMA_VERSION
ARG PARLIAMENT_VERSION
ARG PROSELINT_VERSION
ARG PRE_COMMIT_VERSION
ARG ANSIBLE_VERSION
ARG ANSIBLE_CORE_VERSION
ARG ANSIBLE_LINT_VERSION
RUN \
  --mount=type=cache,target=${DEVCONTAINER_HOME}/.cache/uv,sharing=locked,id=uv \
  # uv
  # https://github.com/astral-sh/uv
  BINARY_NAME="uv" \
  && REPOSITORY_NAME="astral-sh/uv" \
  && TAG_NAME="${UV_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; elif [[ "${TARGETARCH}" == "arm64" ]]; then TARGETARCH="aarch64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TARGETARCH}-unknown-linux-gnu" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${RELEASE_FILE_NAME_WO_EXTENSION}/uv" "${BIN_DIR}" \
  && install -v -m 0755 "${RELEASE_FILE_NAME_WO_EXTENSION}/uvx" "${BIN_DIR}" \
  # pip
  # https://github.com/pypa/pip
  && uv tool install pip=="${PIP_VERSION}" \
  # pytest
  # https://github.com/pytest-dev/pytest
  && uv tool install pytest=="${PYTEST_VERSION}" \
  # ruff
  # https://github.com/astral-sh/ruff
  && uv tool install ruff=="${RUFF_VERSION}" \
  # pylint
  # https://github.com/pylint-dev/pylint
  && uv tool install pylint=="${PYLINT_VERSION}" \
  # mypy
  # https://github.com/python/mypy
  && uv tool install mypy=="${MYPY_VERSION}" \
  # pyright
  # https://github.com/RobertCraigie/pyright-python
  && uv tool install pyright=="${PYRIGHT_VERSION}" \
  # check-jsonschema
  # https://github.com/python-jsonschema/check-jsonschema
  && uv tool install check-jsonschema=="${CHECK_JSONSCHEMA_VERSION}" \
  # parliament
  # https://github.com/duo-labs/parliament
  && uv tool install parliament=="${PARLIAMENT_VERSION}" \
  # proselint
  # https://github.com/amperser/proselint
  # hadolint ignore=SC1091
  && uv tool install proselint=="${PROSELINT_VERSION}" \
  # pre-commit
  # https://github.com/pre-commit/pre-commit
  && uv tool install pre-commit=="${PRE_COMMIT_VERSION}" \
  # ansible
  # https://github.com/ansible/ansible
  && uv tool install ansible=="${ANSIBLE_VERSION}" \
  && uv tool install ansible-core=="${ANSIBLE_CORE_VERSION}" \
  # ansible-lint
  # https://github.com/ansible/ansible-lint
  && uv tool install ansible-lint=="${ANSIBLE_LINT_VERSION}"

# go:
ARG GO_VERSION
ARG GOLANGCI_LINT_VERSION
ENV GOPATH="${DEVCONTAINER_HOME}/opt/go"
ENV PATH="${PATH}:/usr/local/go/bin:${GOPATH}/bin"
WORKDIR /tempdir
RUN \
  # go
  # https://go.dev/
  mkdir -p "${GOPATH}" \
  && RELEASE_FILE_NAME_WO_EXTENSION="go${GO_VERSION}.linux-$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://go.dev/dl/${RELEASE_FILE_NAME}" \
  && tar -C /usr/local -zxvf "${RELEASE_FILE_NAME}" \
  # golangci-lint
  # https://github.com/golangci/golangci-lint
  && BINARY_NAME="golangci-lint" \
  && REPOSITORY_NAME="golangci/golangci-lint" \
  && TAG_NAME="v${GOLANGCI_LINT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${TARGETARCH}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${TARGETARCH}/golangci-lint" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# go install:
ARG GO_JSONNET_VERSION
ARG GOFUMPT_VERSION
ARG GOVULNCHECK_VERSION
ARG HCLFMT_VERSION
ARG DIRENV_VERSION
RUN \
  --mount=type=cache,target=${DEVCONTAINER_HOME}/.cache/go-build,sharing=locked,id=go \
  # gofumpt
  # https://github.com/mvdan/gofumpt
  go install "mvdan.cc/gofumpt@v${GOFUMPT_VERSION}" \
  # govulncheck
  # https://github.com/golang/vuln
  && go install "golang.org/x/vuln/cmd/govulncheck@v${GOVULNCHECK_VERSION}" \
  # go-jsonnet(jsonnet, jsonnet-lint, jsonnetfmt)
  # https://github.com/google/go-jsonnet
  && go install "github.com/google/go-jsonnet/cmd/jsonnet@v${GO_JSONNET_VERSION}" \
  && go install "github.com/google/go-jsonnet/cmd/jsonnet-lint@v${GO_JSONNET_VERSION}" \
  && go install "github.com/google/go-jsonnet/cmd/jsonnetfmt@v${GO_JSONNET_VERSION}" \
  # hclfmt
  # https://github.com/hashicorp/hcl/tree/main/cmd/hclfmt
  && go install "github.com/hashicorp/hcl/v2/cmd/hclfmt@v${HCLFMT_VERSION}" \
  # direnv
  # https://github.com/direnv/direnv
  && go install "github.com/direnv/direnv/v2@v${DIRENV_VERSION}"

# rust:
ARG RUSTUP_VERSION
ARG RUST_VERSION
ENV RUSTUP_HOME="/usr/local/rustup"
ENV CARGO_HOME="/usr/local/cargo"
WORKDIR /tempdir
RUN \
  # rust
  # https://www.rust-lang.org/
  wget --progress=dot:giga "https://static.rust-lang.org/rustup/archive/${RUSTUP_VERSION}/$(uname -m)-unknown-linux-gnu/rustup-init" \
  && chmod +x rustup-init \
  && ./rustup-init -y --no-modify-path --profile minimal --default-toolchain "${RUST_VERSION}" \
  && chmod -R a+w "${RUSTUP_HOME}" "${CARGO_HOME}" \
  && rm -rf /tempdir/*

# cargo:
ARG SD_VERSION
ARG DOTENV_LINTER_VERSION
ARG STARSHIP_VERSION
WORKDIR /tempdir
ENV PATH="${CARGO_HOME}/bin:${PATH}"
RUN \
  # sd
  # https://github.com/chmln/sd
  cargo install \
  "sd@${SD_VERSION}" \
  # dotenv-linter
  # https://github.com/dotenv-linter/dotenv-linter
  "dotenv-linter@${DOTENV_LINTER_VERSION}" \
  # starship
  # https://github.com/starship/starship
  "starship@${STARSHIP_VERSION}"

# terraform:
ARG TERRAFORM_VERSION
ARG TERRAGRUNT_VERSION
ARG TFLINT_VERSION
ARG HCLEDIT_VERSION
ARG TERRAFORM_DOCS_VERSION
ARG TF_SUMMARIZE_VERSION
ARG INFRACOST_VERSION
WORKDIR /tempdir
RUN \
  # terraform
  # https://github.com/hashicorp/terraform
  BINARY_NAME="terraform" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${TERRAFORM_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.zip" \
  && wget --progress=dot:giga "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/${RELEASE_FILE_NAME}" \
  && unzip "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # terragrunt
  # https://github.com/gruntwork-io/terragrunt
  && BINARY_NAME="terragrunt" \
  && REPOSITORY_NAME="gruntwork-io/terragrunt" \
  && TAG_NAME="v${TERRAGRUNT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}_linux_${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # tflint
  # https://github.com/terraform-linters/tflint
  && BINARY_NAME="tflint" \
  && REPOSITORY_NAME="terraform-linters/tflint" \
  && TAG_NAME="v${TFLINT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.zip" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && unzip "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # terraform-docs
  # https://github.com/terraform-docs/terraform-docs
  && BINARY_NAME="terraform-docs" \
  && REPOSITORY_NAME="terraform-docs/terraform-docs" \
  && TAG_NAME="v${TERRAFORM_DOCS_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TAG_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # tf-summarize
  # https://github.com/dineshba/tf-summarize
  && BINARY_NAME="tf-summarize" \
  && REPOSITORY_NAME="dineshba/tf-summarize" \
  && TAG_NAME="${TF_SUMMARIZE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/v${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # infracost
  # https://github.com/infracost/infracost
  && BINARY_NAME="infracost" \
  && REPOSITORY_NAME="infracost/infracost" \
  && TAG_NAME="v${INFRACOST_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME_WO_EXTENSION}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # hcledit
  # https://github.com/mercari/hcledit
  && BINARY_NAME="hcledit" \
  && REPOSITORY_NAME="mercari/hcledit" \
  && TAG_NAME="v${HCLEDIT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${HCLEDIT_VERSION}_Linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "bin/${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# k8s:
ARG KUBERNETES_VERSION
ARG MINIKUBE_VERSION
ARG HELM_VERSION
ARG HELMFILE_VERSION
ARG HELM_DIFF_VERSION
ARG K0S_VERSION
ARG K0SCTL_VERSION
ARG PLUTO_VERSION
ARG POLARIS_VERSION
ARG KUBE_SCORE_VERSION
ARG KUBE_LINTER_VERSION
ARG KUBECONFORM_VERSION
ARG KICS_VERSION
ARG KUBESCAPE_VERSION
ARG CONFTEST_VERSION
ARG ARGOCD_CLI_VERSION
# hadolint ignore=DL3003
RUN \
  # kubectl
  # https://github.com/kubernetes/kubectl
  # https://github.com/kubernetes/kubernetes
  BINARY_NAME="kubectl" \
  && TAG_NAME="v${KUBERNETES_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && wget --progress=dot:giga "https://dl.k8s.io/release/${TAG_NAME}/bin/linux/${TARGETARCH}/kubectl" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # minikube
  # https://github.com/kubernetes/minikube
  && BINARY_NAME="minikube" \
  && REPOSITORY_NAME="kubernetes/minikube" \
  && TAG_NAME="v${MINIKUBE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "out/${RELEASE_FILE_NAME_WO_EXTENSION}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # helm
  # https://github.com/helm/helm
  && BINARY_NAME="helm" \
  && REPOSITORY_NAME="helm/helm" \
  && TAG_NAME="v${HELM_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${TAG_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://get.helm.sh/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "linux-${TARGETARCH}/${BINARY_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # helm-diff
  # https://github.com/databus23/helm-diff
  && helm plugin install https://github.com/databus23/helm-diff --version "${HELM_DIFF_VERSION}" \
  # helmfile
  # https://github.com/helmfile/helmfile
  && BINARY_NAME="helmfile" \
  && REPOSITORY_NAME="helmfile/helmfile" \
  && TAG_NAME="v${HELMFILE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${HELMFILE_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # k0s
  # https://github.com/k0sproject/k0s
  && BINARY_NAME="k0s" \
  && REPOSITORY_NAME="k0sproject/k0s" \
  && TAG_NAME="v${K0S_VERSION}%2Bk0s.0" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-${TAG_NAME}-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${BINARY_NAME}-v${K0S_VERSION}+k0s.0-${TARGETARCH}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # k0sctl
  # https://github.com/k0sproject/k0sctl
  && BINARY_NAME="k0sctl" \
  && REPOSITORY_NAME="k0sproject/k0sctl" \
  && TAG_NAME="v${K0SCTL_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # pluto
  # https://github.com/FairwindsOps/pluto
  && BINARY_NAME="pluto" \
  && REPOSITORY_NAME="FairwindsOps/pluto" \
  && TAG_NAME="v${PLUTO_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${PLUTO_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # polaris
  # https://github.com/FairwindsOps/polaris
  && BINARY_NAME="polaris" \
  && REPOSITORY_NAME="FairwindsOps/polaris" \
  && TAG_NAME="${POLARIS_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # kube-score
  # https://github.com/zegl/kube-score
  && BINARY_NAME="kube-score" \
  && REPOSITORY_NAME="zegl/kube-score" \
  && TAG_NAME="v${KUBE_SCORE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${KUBE_SCORE_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # kube-linter
  # https://github.com/stackrox/kube-linter
  && BINARY_NAME="kube-linter" \
  && REPOSITORY_NAME="stackrox/kube-linter" \
  && TAG_NAME="v${KUBE_LINTER_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux_${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # kubeconform
  # https://github.com/yannh/kubeconform
  && BINARY_NAME="kubeconform" \
  && REPOSITORY_NAME="yannh/kubeconform" \
  && TAG_NAME="v${KUBECONFORM_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # kics
  # https://github.com/Checkmarx/kics
  && git clone --depth 1 --single-branch --branch "v${KICS_VERSION}" https://github.com/Checkmarx/kics \
  && cd kics \
  && go mod vendor \
  && make build \
  && install -v -m 0755 ./bin/kics "${BIN_DIR}" \
  # kubescape
  # https://github.com/kubescape/kubescape
  && BINARY_NAME="kubescape" \
  && REPOSITORY_NAME="kubescape/kubescape" \
  && TAG_NAME="v${KUBESCAPE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "arm64" ]]; then \
  RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-arm64-ubuntu-latest"; \
  else \
  RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-ubuntu-latest"; \
  fi \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME_WO_EXTENSION}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # conftest
  # https://github.com/open-policy-agent/conftest
  && BINARY_NAME="conftest" \
  && REPOSITORY_NAME="open-policy-agent/conftest" \
  && TAG_NAME="v${CONFTEST_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${CONFTEST_VERSION}_Linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # argocd cli
  # https://github.com/argoproj/argo-cd
  && BINARY_NAME="argocd" \
  && REPOSITORY_NAME="argoproj/argo-cd" \
  && TAG_NAME="v${ARGOCD_CLI_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# github-actions:
ARG ACTIONLINT_VERSION
ARG ACTION_VALIDATOR_VERSION
ARG ACT_VERSION
ARG REVIEWDOG_VERSION
WORKDIR /tempdir
RUN \
  # actionlint
  # https://github.com/rhysd/actionlint
  BINARY_NAME="actionlint" \
  && REPOSITORY_NAME="rhysd/actionlint" \
  && TAG_NAME="v${ACTIONLINT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${ACTIONLINT_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # action-validator
  # https://github.com/mpalmer/action-validator
  && BINARY_NAME="action-validator" \
  && REPOSITORY_NAME="mpalmer/action-validator" \
  && TAG_NAME="v${ACTION_VALIDATOR_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}_linux_${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # act
  # https://github.com/nektos/act
  && BINARY_NAME="act" \
  && REPOSITORY_NAME="nektos/act" \
  && TAG_NAME="v${ACT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_Linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # reviewdog
  # https://github.com/reviewdog/reviewdog
  && BINARY_NAME="reviewdog" \
  && REPOSITORY_NAME="reviewdog/reviewdog" \
  && TAG_NAME="v${REVIEWDOG_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${REVIEWDOG_VERSION}_Linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "$(go env GOPATH)/bin" \
  && rm -rf /tempdir/*

# IaC:
ARG ECSPRESSO_VERSION
ARG TRIVY_VERSION
RUN \
  # ecspresso
  # https://github.com/kayac/ecspresso
  BINARY_NAME="ecspresso" \
  && REPOSITORY_NAME="kayac/ecspresso" \
  && TAG_NAME="v${ECSPRESSO_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${ECSPRESSO_VERSION}_linux_${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # trivy
  # https://github.com/aquasecurity/trivy
  && BINARY_NAME="trivy" \
  && REPOSITORY_NAME="aquasecurity/trivy" \
  && TAG_NAME="v${TRIVY_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="64bit"; elif [[ "${TARGETARCH}" == "arm64" ]]; then TARGETARCH="ARM64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_${TRIVY_VERSION}_Linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# config:
ARG CHECKMAKE_VERSION
ARG TAPLO_VERSION
ARG EDITORCONFIG_CHECKER_VERSION
WORKDIR /tempdir
RUN \
  # checkmake
  # https://github.com/mrtazz/checkmake
  git clone --depth 1 --single-branch --branch "${CHECKMAKE_VERSION}" https://github.com/mrtazz/checkmake \
  && export BUILDER_NAME="docker" \
  && export BUILDER_EMAIL="docker@builder" \
  && make -C checkmake \
  && install -v -m 0755 checkmake/checkmake "${BIN_DIR}" \
  # taplo
  # https://github.com/tamasfe/taplo
  && BINARY_NAME="taplo" \
  && REPOSITORY_NAME="tamasfe/taplo" \
  && TAG_NAME="${TAPLO_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; elif [[ "${TARGETARCH}" == "arm64" ]]; then TARGETARCH="aarch64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && gunzip -c "${RELEASE_FILE_NAME}" > "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # editorconfig-checker
  # https://github.com/editorconfig-checker/editorconfig-checker
  && BINARY_NAME="ec" \
  && REPOSITORY_NAME="editorconfig-checker/editorconfig-checker" \
  && TAG_NAME="v${EDITORCONFIG_CHECKER_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-linux-${TARGETARCH}" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "./bin/${RELEASE_FILE_NAME_WO_EXTENSION}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# misc:
ARG LS_LINT_VERSION
ARG SLACK_CLI_VERSION
RUN \
  # ls-lint
  # https://github.com/loeffel-io/ls-lint
  BINARY_NAME="ls-lint" \
  && REPOSITORY_NAME="loeffel-io/ls-lint" \
  && TAG_NAME="v${LS_LINT_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && RELEASE_FILE_NAME="${BINARY_NAME}-linux-${TARGETARCH}" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && mv -v "${RELEASE_FILE_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  # slack cli
  # https://github.com/slackapi/slack-cli
  && BINARY_NAME="slack" \
  && REPOSITORY_NAME="slackapi/slack-cli" \
  && TAG_NAME="v${SLACK_CLI_VERSION}" \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}_cli_${SLACK_CLI_VERSION}_linux_64-bit" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && mv -v "bin/${BINARY_NAME}" "${BINARY_NAME}" \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# terminal:
ARG ZOXIDE_VERSION
WORKDIR /tempdir
RUN \
  # zoxide
  # https://github.com/ajeetdsouza/zoxide
  BINARY_NAME="zoxide" \
  && REPOSITORY_NAME="ajeetdsouza/zoxide" \
  && TAG_NAME="v${ZOXIDE_VERSION}" \
  && TARGETARCH="$(dpkg --print-architecture)" \
  && if [[ "${TARGETARCH}" == "amd64" ]]; then TARGETARCH="x86_64"; elif [[ "${TARGETARCH}" == "arm64" ]]; then TARGETARCH="aarch64"; fi \
  && RELEASE_FILE_NAME_WO_EXTENSION="${BINARY_NAME}-${ZOXIDE_VERSION}-${TARGETARCH}-unknown-linux-musl" \
  && RELEASE_FILE_NAME="${RELEASE_FILE_NAME_WO_EXTENSION}.tar.gz" \
  && wget --progress=dot:giga "https://github.com/${REPOSITORY_NAME}/releases/download/${TAG_NAME}/${RELEASE_FILE_NAME}" \
  && tar -zxvf "${RELEASE_FILE_NAME}" \
  && cp -vR ./man /usr/local/share \
  && install -v -m 0755 "${BINARY_NAME}" "${BIN_DIR}" \
  && rm -rf /tempdir/*

# docker:
ARG MOBY_VERSION
ARG DOCKER_CLI_VERSION
ARG DOCKER_BUILDX_VERSION
ARG DOCKER_COMPOSE_VERSION
ARG CONTAINERD_VERSION
# hadolint ignore=SC1091,DL3009
RUN \
  # docker cli(for docker compose config, etc.)
  # https://docs.docker.com/engine/install/ubuntu/
  --mount=type=cache,target=/var/cache/apt,sharing=locked,id=apt-cache \
  --mount=type=cache,target=/var/lib/apt,sharing=locked,id=apt-lib \
  install -m 0755 -d /etc/apt/keyrings \
  && curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg \
  && chmod a+r /etc/apt/keyrings/docker.gpg \
  && echo \
  "deb [arch=\"$(dpkg --print-architecture)\" signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  \"$(. /etc/os-release && echo "${VERSION_CODENAME}")\" stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null \
  && apt-get update -y \
  && apt-get install -y \
  --no-install-recommends \
  docker-ce="5:${MOBY_VERSION}*" \
  docker-ce-cli="5:${DOCKER_CLI_VERSION}*" \
  docker-compose-plugin="${DOCKER_COMPOSE_VERSION}*" \
  docker-buildx-plugin="${DOCKER_BUILDX_VERSION}*" \
  containerd.io="${CONTAINERD_VERSION}*"

WORKDIR "${DEVCONTAINER_HOME}"

RUN \
  # Setup locale
  locale-gen en_US.UTF-8 \
  # Cleanup: apt
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* \
  # Cleanup: tempdir
  && rm -rf /tempdir
