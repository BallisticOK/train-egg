#!/bin/bash
# Runs once, when the server is installed.
set -euo pipefail
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates curl git >/dev/null
root="${SERVER_ROOT:-/mnt/server}"
mkdir -p "$root" && cd "$root"

if [ -n "${GIT_ADDRESS:-}" ]; then
    if [ -d .git ]; then
        echo "There is a project here already; it is updated when the server starts"
    else
        auth=()
        if [ -n "${ACCESS_TOKEN:-}" ]; then
            auth=(-c "http.extraHeader=Authorization: Basic $(printf '%s:%s' "${USERNAME:-git}" "$ACCESS_TOKEN" | base64 | tr -d '\n')")
        fi
        branch=()
        if [ -n "${BRANCH:-}" ]; then branch=(--branch "$BRANCH"); fi
        rm -rf .clone
        GIT_TERMINAL_PROMPT=0 git "${auth[@]}" clone --depth 1 "${branch[@]}" "$GIT_ADDRESS" .clone
        # Uploaded files make way for the repository, but are kept; so are
        # settings such as .env, which stay where they are.
        if [ -n "$(ls -A . | grep -v '^\.' || true)" ]; then
            aside="before-git-$(date +%s)"
            mkdir "$aside"
            for f in *; do [[ "$f" == before-git-* ]] || mv -- "$f" "$aside/"; done
            echo "The files that were here are in $aside now"
        fi
        mv .clone/.git .git && rm -rf .clone
        # Puts back every file of the repository.
        git -c safe.directory="$PWD" reset --quiet --hard
    fi
elif [ -z "$(find . -maxdepth 3 -name manifest.freight -not -path './.train/*' -print -quit)" ]; then
    mkdir -p src
    case "${STARTER:-website}" in
@STARTERS@
    none) echo "Upload your project and start the server" ;;
    *) echo "There is no starter called ${STARTER}" >&2; exit 1 ;;
    esac
fi

mkdir -p .train
cat > .train/start.sh <<'START_SH'
@START@
START_SH
# Not part of anyone's project.
if [ -d .git ]; then
    for line in .train/ .env build/ before-git-*/; do grep -qxF "$line" .git/info/exclude 2>/dev/null || echo "$line" >> .git/info/exclude; done
fi
bash .train/start.sh install
echo "All aboard: the server is ready to start"
