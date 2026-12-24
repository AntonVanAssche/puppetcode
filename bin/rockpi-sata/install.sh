#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly SCRIPTS_DIR="/usr/bin/rockpi-sata"
readonly SERVICE_FILE="/lib/systemd/system/rockpi-sata.service"
readonly VENV_DIR="/usr/share/rockpi-sata/venv"
readonly BACKUP_ROOT="/var/backups/rockpi-sata"
BACKUP_DIR=""
BOOT_CONFIG=""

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

find_boot_config() {
    if [[ -f /boot/firmware/config.txt ]]; then
        printf '%s\n' /boot/firmware/config.txt
    elif [[ -f /boot/config.txt ]]; then
        printf '%s\n' /boot/config.txt
    else
        error "Could not find the Raspberry Pi config.txt."
    fi
}

backup_previous_install() {
    local timestamp

    timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
    install -d -m 0700 "${BACKUP_ROOT}"
    BACKUP_DIR="$(mktemp -d "${BACKUP_ROOT}/upgrade-${timestamp}.XXXXXX")"
    install -d -m 0700 \
        "${BACKUP_DIR}/usr/bin" \
        "${BACKUP_DIR}/lib/systemd/system"

    if [[ -d "${SCRIPTS_DIR}" ]]; then
        cp -a "${SCRIPTS_DIR}" "${BACKUP_DIR}/usr/bin/"
    else
        touch "${BACKUP_DIR}/scripts-missing"
    fi

    if [[ -f "${SERVICE_FILE}" ]]; then
        cp -a "${SERVICE_FILE}" "${BACKUP_DIR}/lib/systemd/system/"
    else
        touch "${BACKUP_DIR}/service-missing"
    fi

    cp -a "${BOOT_CONFIG}" "${BACKUP_DIR}/boot-config.txt"
    printf '%s\n' "${BOOT_CONFIG}" > "${BACKUP_DIR}/boot-config.path"
    if systemctl is-active --quiet rockpi-sata.service; then
        touch "${BACKUP_DIR}/service-active"
    fi
    if systemctl is-enabled --quiet rockpi-sata.service; then
        touch "${BACKUP_DIR}/service-enabled"
    fi

    printf '%s\n' "${BACKUP_DIR}" > "${BACKUP_ROOT}/latest.tmp"
    mv "${BACKUP_ROOT}/latest.tmp" "${BACKUP_ROOT}/latest"
    info "Saved rollback files to ${BACKUP_DIR}."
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
    local script
    local font

    for script in fan main misc oled; do
        install -D -m 0644 \
            "${SCRIPT_DIR}/usr/bin/rockpi-sata/${script}.py" \
            "${SCRIPTS_DIR}/${script}.py"
    done

    install -D -m 0644 \
        "${SCRIPT_DIR}/usr/bin/rockpi-sata/requirements.txt" \
        "${SCRIPTS_DIR}/requirements.txt"

    for font in "${SCRIPT_DIR}"/usr/bin/rockpi-sata/fonts/*.ttf; do
        install -D -m 0644 "${font}" "${SCRIPTS_DIR}/fonts/$(basename "${font}")"
    done

    install -D -m 0644 \
        "${SCRIPT_DIR}/usr/bin/rockpi-sata/env/rpi4.env" \
        "${SCRIPTS_DIR}/env/rpi4.env"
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
    BOOT_CONFIG="$(find_boot_config)"
    backup_previous_install
    install_dependencies
    stop_existing_service
    install_scripts
    install_config
    install_service
    python3 "${SCRIPTS_DIR}/misc.py" open_w1_i2c
    info "Installation is ready. Reboot to apply the Raspberry Pi OS overlays."
}

main "$@"
