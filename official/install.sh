#!/bin/bash
# Train installation script
#
# Server files: /mnt/server
set -e
mkdir -p /mnt/server
cd /mnt/server

## project
if [ -d .git ]; then
    echo "There is a repository here already, it is updated at the next start"
elif [ -n "${GIT_ADDRESS}" ]; then
    if [ -n "$(ls -A . | grep -vx .train)" ]; then
        echo "/mnt/server is not empty, closing out without touching anything"
        exit 10
    fi
    rm -rf .train
    AUTH=()
    if [ -n "${ACCESS_TOKEN}" ]; then
        AUTH=(-c "http.extraHeader=Authorization: Basic $(printf '%s:%s' "${USERNAME:-git}" "${ACCESS_TOKEN}" | base64 -w 0)")
    fi
    git "${AUTH[@]}" clone ${BRANCH:+--branch "${BRANCH}"} "${GIT_ADDRESS}" .
    # Keep the login for the pull at startup. It is readable by the server's users only.
    if [ -n "${ACCESS_TOKEN}" ]; then git config http.extraHeader "${AUTH[1]#http.extraHeader=}"; fi
    echo ".train/" >> .git/info/exclude
elif [ ! -f manifest.freight ]; then
    mkdir -p src
    cat > manifest.freight <<'MANIFEST'
@MANIFEST@
MANIFEST
    cat > src/main.train <<'MAIN'
@MAIN@
MAIN
fi

## toolchain
RELEASES="https://github.com/cachenetworks/Train/releases"
if [ -z "${TRAIN_VERSION}" ] || [ "${TRAIN_VERSION}" == "latest" ]; then
    TRAIN_VERSION=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "${RELEASES}/latest" | sed -n 's|.*/tag/v||p')
fi
FILE="train-${TRAIN_VERSION#v}-linux-x86_64.tar.gz"
echo "Fetching Train ${TRAIN_VERSION}"
curl -fsSL -o "/tmp/${FILE}" "${RELEASES}/download/v${TRAIN_VERSION#v}/${FILE}"
SUM=$(curl -fsSL "${RELEASES}/download/v${TRAIN_VERSION#v}/${FILE}.sha256" | cut -d' ' -f1)
echo "${SUM}  /tmp/${FILE}" | sha256sum -c -
rm -rf .train/toolchain
mkdir -p .train/toolchain
tar --no-same-owner -xzf "/tmp/${FILE}" -C .train/toolchain --strip-components=1

echo "install complete"
