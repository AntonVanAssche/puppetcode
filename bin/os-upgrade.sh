#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

readonly PINNED_PACKAGES="/etc/puppetcode/pinned-packages"

if ((EUID != 0)); then
    echo "os-upgrade.sh must be run as root." >&2
    exit 1
fi

declare -a newly_held=()

release_new_holds() {
    if ((${#newly_held[@]})); then
        /usr/bin/apt-mark unhold "${newly_held[@]}" >/dev/null
    fi
}

trap release_new_holds EXIT

while IFS= read -r package || [[ -n "${package}" ]]; do
    package="${package%%#*}"
    package="${package//[[:space:]]/}"
    [[ -z "${package}" ]] && continue

    if [[ ! "${package}" =~ ^[a-z0-9][a-z0-9+.-]*$ ]]; then
        echo "Invalid pinned package name: ${package}" >&2
        exit 1
    fi

    if grep -qx 'installed' < <(dpkg-query -W -f='${db:Status-Status}' "${package}" 2>/dev/null); then
        if ! grep -Fxq "${package}" < <(/usr/bin/apt-mark showhold); then
            /usr/bin/apt-mark hold "${package}" >/dev/null
            newly_held+=("${package}")
        fi
    fi
done < "${PINNED_PACKAGES}"

/usr/bin/apt-get update
/usr/bin/apt-get upgrade --with-new-pkgs -y
