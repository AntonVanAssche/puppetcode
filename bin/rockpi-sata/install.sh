#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly SCRIPTS_DIR="/usr/bin/rockpi-sata"
readonly SERVICE_FILE="/lib/systemd/system/rockpi-sata.service"
readonly VENV_DIR="/usr/share/rockpi-sata/venv"

error() {
    printf 'Error: %s\n' "$1" >&2
    exit 1
}

info() {
    printf 'Info: %s\n' "$1"
}

[[ "${EUID}" -eq 0 ]] || error "Root privileges are required to run this."
[[ -f /etc/os-release ]] || error "This installer requires a systemd-based Linux distribution."

. /etc/os-release

case "${ID}" in
    debian|raspbian|ubuntu)
        info "${ID} detected."
        ;;
    *)
        error "${ID} is not supported."
        ;;
esac

check_sata_mounts() {
    local mounts
    mounts="$(python3 - <<'PY'
import json
import re
import subprocess

devices = json.loads(subprocess.check_output([
    'lsblk', '--json', '--paths', '--output', 'NAME,MOUNTPOINTS'
]))['blockdevices']
mounted = set()


def visit(device, sata_device=False):
    name = device['name']
    sata_device = sata_device or re.fullmatch(r'/dev/sd[a-d]', name) is not None
    if sata_device:
        for mountpoint in device.get('mountpoints') or []:
            if mountpoint:
                mounted.add(f'{name} mounted at {mountpoint}')
    for child in device.get('children') or []:
        visit(child, sata_device)


for device in devices:
    visit(device)

print('\n'.join(sorted(mounted)))
PY
)"

    [[ -z "${mounts}" ]] || error \
        "Unmount SATA disks before upgrading; stopping the service powers off the SATA ports:
${mounts}"
}

install_dependencies() {
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        python3-libgpiod \
        python3-pil \
        python3-venv

    python3 -m venv --system-site-packages "${VENV_DIR}"
    "${VENV_DIR}/bin/python3" -m pip install --upgrade pip
    "${VENV_DIR}/bin/python3" -m pip install --upgrade \
        --requirement "${SCRIPT_DIR}/usr/bin/rockpi-sata/requirements.txt"
}

stop_existing_service() {
    if systemctl is-active --quiet rockpi-sata.service; then
        info "Stopping the existing service."
        systemctl stop rockpi-sata.service
    fi
}

install_scripts() {
    local source_dir="${SCRIPT_DIR}/usr/bin/rockpi-sata"
    local package
    local source_file

    install -d -m 0755 "${SCRIPTS_DIR}"
    for source_file in main.py requirements.txt; do
        install -D -m 0644 "${source_dir}/${source_file}" "${SCRIPTS_DIR}/${source_file}"
    done

    for package in config hardware system; do
        install -d -m 0755 "${SCRIPTS_DIR}/${package}"
        while IFS= read -r -d '' source_file; do
            local relative_path="${source_file#"${source_dir}/"}"
            install -D -m 0644 "${source_file}" "${SCRIPTS_DIR}/${relative_path}"
        done < <(find "${source_dir}/${package}" -type f -name '*.py' -print0)
    done

    # Remove obsolete flat-module files from installations upgraded in place.
    for f in config.py fan.py misc.py oled.py; do
        rm -f -- "${SCRIPTS_DIR}/${f}"
    done

    if [[ -d "${source_dir}/fonts" ]]; then
        while IFS= read -r -d '' source_file; do
            install -D -m 0644 "${source_file}" \
                "${SCRIPTS_DIR}/fonts/$(basename "${source_file}")"
        done < <(find "${source_dir}/fonts" -type f -name '*.ttf' -print0)
    fi

    install -D -m 0644 \
        "${source_dir}/env/rpi4.env" "${SCRIPTS_DIR}/env/rpi4.env"
}

install_config() {
    if [[ ! -f /etc/rockpi-sata.conf ]]; then
        info "Installing default configuration."
        install -m 0644 "${SCRIPT_DIR}/etc/rockpi-sata.conf" /etc/rockpi-sata.conf
    else
        info "Keeping existing /etc/rockpi-sata.conf."
    fi

    if [[ ! -f /etc/rockpi-sata.env ]]; then
        info "Installing Raspberry Pi 4 GPIO configuration."
        install -m 0644 \
            "${SCRIPT_DIR}/usr/bin/rockpi-sata/env/rpi4.env" \
            /etc/rockpi-sata.env
    else
        info "Keeping existing /etc/rockpi-sata.env."
    fi
}

install_service() {
    install -D -m 0644 \
        "${SCRIPT_DIR}/lib/systemd/system/rockpi-sata.service" \
        "${SERVICE_FILE}"
    systemctl daemon-reload
    systemctl enable rockpi-sata.service
}

main() {
    check_sata_mounts
    install_dependencies
    stop_existing_service
    install_scripts
    install_config
    install_service
    PYTHONPATH="${SCRIPTS_DIR}" python3 -c \
        'from system.boot_config import enable_required_overlays; enable_required_overlays()'
    info "Installation is ready. Reboot to apply the Raspberry Pi OS overlays."
}

main "$@"
