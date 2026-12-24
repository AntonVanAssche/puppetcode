#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

readonly BACKUP_ROOT="/var/backups/rockpi-sata"
readonly SCRIPTS_DIR="/usr/bin/rockpi-sata"
readonly SERVICE_FILE="/lib/systemd/system/rockpi-sata.service"

error() {
    printf 'Error: %s\n' "$1" >&2
    exit 1
}

[[ "${EUID}" -eq 0 ]] || error "Root privileges are required to run this."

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
        "Unmount SATA disks before rollback; stopping the service powers off the SATA ports:
${mounts}"
}

backup_dir="${1:-}"
if [[ -z "${backup_dir}" ]]; then
    [[ -f "${BACKUP_ROOT}/latest" ]] || error "No upgrade backup was found."
    backup_dir="$(cat "${BACKUP_ROOT}/latest")"
fi

backup_dir="$(realpath -e -- "${backup_dir}")"
case "${backup_dir}" in
    "${BACKUP_ROOT}"/upgrade-*)
        ;;
    *)
        error "The backup must be inside ${BACKUP_ROOT}."
        ;;
esac

[[ -f "${backup_dir}/boot-config.path" ]] || error "The backup is incomplete."
check_sata_mounts

if systemctl is-active --quiet rockpi-sata.service; then
    systemctl stop rockpi-sata.service
fi

if [[ -f "${backup_dir}/scripts-missing" ]]; then
    rm -rf -- "${SCRIPTS_DIR}"
else
    [[ -d "${backup_dir}/usr/bin/rockpi-sata" ]] || error "The script backup is missing."
    rm -rf -- "${SCRIPTS_DIR}"
    cp -a "${backup_dir}/usr/bin/rockpi-sata" "${SCRIPTS_DIR}"
fi

if [[ -f "${backup_dir}/service-missing" ]]; then
    rm -f -- "${SERVICE_FILE}"
else
    [[ -f "${backup_dir}/lib/systemd/system/rockpi-sata.service" ]] || \
        error "The systemd unit backup is missing."
    cp -a "${backup_dir}/lib/systemd/system/rockpi-sata.service" "${SERVICE_FILE}"
fi

boot_config="$(cat "${backup_dir}/boot-config.path")"
[[ -f "${backup_dir}/boot-config.txt" ]] || error "The boot configuration backup is missing."
cp -a "${boot_config}" "${backup_dir}/boot-config.after-upgrade.txt"
cp -a "${backup_dir}/boot-config.txt" "${boot_config}"

systemctl daemon-reload
if [[ -f "${backup_dir}/service-enabled" ]]; then
    systemctl enable rockpi-sata.service
else
    systemctl disable rockpi-sata.service
fi

if [[ -f "${backup_dir}/service-active" ]]; then
    systemctl start rockpi-sata.service
fi

printf 'Restored firmware from %s. Reboot to restore the saved boot configuration.\n' \
    "${backup_dir}"
