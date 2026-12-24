#!/bin/bash
# Fetches Train when needed, updates and builds the project, and runs it.
# With `install` it only fetches Train.
home="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$home" || exit 1
export TRAIN_HOME="$home/.train"
say() { echo "[train] $*"; }
# Panels write a switch as 1 or as true.
on() { case "${1,,}" in 1|true|yes|on) true ;; *) false ;; esac; }

# Settings from .env. What is set in the panel comes first.
if [ -f .env ]; then
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*=[[:space:]]*(.*)$ ]] || continue
        name="${BASH_REMATCH[2]}" value="${BASH_REMATCH[3]}"
        value="${value%"${value##*[![:space:]]}"}"
        if [[ "$value" =~ ^\"(.*)\"$ || "$value" =~ ^\'(.*)\'$ ]]; then value="${BASH_REMATCH[1]}"; fi
        [ -n "${!name:-}" ] || export "$name=$value"
    done < .env
fi
# Websites listen on the port the panel gave this server.
export PORT="${SERVER_PORT:-${PORT:-8080}}"

# ---- the toolchain ----
releases=https://github.com/cachenetworks/Train/releases
want="${TRAIN_VERSION:-latest}"
have="$(cat .train/toolchain/VERSION.installed 2>/dev/null)"
if [ "$want" = latest ]; then
    # `latest` leads to the page of the newest release, .../tag/v2.2.0
    found="$(curl -fsSLI -m 20 -o /dev/null -w '%{url_effective}' "$releases/latest" | sed -n 's|.*/tag/v||p')"
    want="${found:-$have}"
fi
want="${want#v}"
if ! [[ "$want" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    say "Cannot tell which version of Train to use (\"$want\"). Set Train Version to one such as 2.2.0."
    exit 1
fi
if [ "$want" != "$have" ]; then
    say "Fetching Train $want"
    file="train-$want-linux-x86_64.tar.gz"
    rm -rf .train/fetch && mkdir -p .train/fetch/new
    if curl -fsSL -m 300 -o ".train/fetch/$file" "$releases/download/v$want/$file" &&
        sum="$(curl -fsSL -m 60 "$releases/download/v$want/$file.sha256" | tr -d '\r' | cut -d' ' -f1)" &&
        [ -n "$sum" ] && echo "$sum  .train/fetch/$file" | sha256sum -c --quiet - &&
        tar --no-same-owner -xzf ".train/fetch/$file" -C .train/fetch/new --strip-components=1; then
        echo "$want" > .train/fetch/new/VERSION.installed
        rm -rf .train/toolchain && mv .train/fetch/new .train/toolchain
    elif [ -n "$have" ]; then
        say "That did not work; staying with Train $have"
    else
        say "Could not fetch Train $want"
        exit 1
    fi
    rm -rf .train/fetch
fi
export PATH="$home/.train/toolchain/bin:$PATH"
[ "${1:-}" = install ] && exit 0

# ---- the project ----
if [ -d .git ] && on "${AUTO_UPDATE:-1}"; then
    say "Updating from Git"
    auth=()
    if [ -n "${ACCESS_TOKEN:-}" ]; then
        auth=(-c "http.extraHeader=Authorization: Basic $(printf '%s:%s' "${USERNAME:-git}" "$ACCESS_TOKEN" | base64 | tr -d '\n')")
    fi
    was="$(git rev-parse HEAD 2>/dev/null)"
    if GIT_TERMINAL_PROMPT=0 git "${auth[@]}" pull --quiet --ff-only; then
        if [ "$was" = "$(git rev-parse HEAD)" ]; then say "No news; at: $(git log -1 --format='%h %s')"
        else say "Updated to: $(git log -1 --format='%h %s')"; fi
    else say "The update failed; using what is here"; fi
fi
# The program has no business with these.
unset ACCESS_TOKEN USERNAME

cd "${PROJECT_DIR:-.}" 2>/dev/null || { say "There is no folder ${PROJECT_DIR}"; exit 1; }
if [ ! -f manifest.freight ]; then
    say "There is no manifest.freight here. Upload a Train project, or set Project Folder to the folder it is in."
    exit 1
fi
name="$(sed -n 's/^[[:space:]]*name:[[:space:]]*"\([^"]*\)".*/\1/p' manifest.freight | head -n 1)"
mode=debug flags=()
if on "${RELEASE:-1}"; then mode=release flags=(--release); fi
version="$(cat "$home/.train/toolchain/VERSION.installed")"
program="build/$mode/$name"
# A fingerprint of everything that goes into the program: with nothing changed
# since the last build there is nothing to build.
fingerprint() {
    { echo "$version $mode $PWD"
      find "$home" \( -name .train -o -name .git -o -name build -o -name "before-git-*" \) -prune -o -type f \
          \( -name '*.train' -o -name '*.carriage' -o -name '*.freight' -o -name freight.lock -o -path '*/src/*' \) -print0 |
          LC_ALL=C sort -z | xargs -0 sha256sum; } | sha256sum | cut -d' ' -f1
}
if [ -x "$program" ] && [ "$(fingerprint)" = "$(cat "build/$mode/.fingerprint" 2>/dev/null)" ]; then
    say "Nothing changed since the last build"
else
    say "Building $name with Train $version. It is not running until this is done."
    began=$SECONDS
    # The compiler can be silent for long: show that it is still at work.
    ( while sleep 15; do say "Still building, $((SECONDS - began)) seconds so far"; done ) &
    ticker=$!
    train build "${flags[@]}"
    built=$?
    kill "$ticker" 2>/dev/null
    wait "$ticker" 2>/dev/null
    if [ "$built" = 0 ]; then
        say "Built in $((SECONDS - began)) seconds"
        # The build may have written freight.lock, which counts too.
        fingerprint > "build/$mode/.fingerprint"
    elif [ -x "$program" ]; then say "The build failed; running the last one that worked"
    else say "The build failed"; exit 1; fi
fi
say "Departing: $name is running now"
# RUN_ARGS is split at spaces on purpose.
# shellcheck disable=SC2086
exec "./$program" ${RUN_ARGS:-}
