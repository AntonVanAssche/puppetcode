# Agent instructions

This directory contains the custom Rock Pi SATA firmware deployed on Marge, the
homelab NAS.

## Hardware and upstream firmware

Marge uses the
[Radxa Dual/Quad SATA HAT](https://wiki.radxa.com/Dual_Quad_SATA_HAT) with four
SATA disks.

The firmware in this directory is based on the official Radxa firmware but
contains significant custom modifications. The repository-maintained
implementation is the source of truth.

The official Radxa documentation and upstream firmware may not reflect the
behavior or functionality of this customized implementation.

Important customizations include:

- Configuration hot reloading through `systemctl reload rockpi-sata.service`,
  which is not supported by the official firmware.
- Other repository-specific modifications to the firmware, service
  configuration, and installation procedures.

Do not replace custom functionality with upstream implementations without
understanding the implications.

## Development guidelines

- Inspect the existing implementation before modifying firmware components.
- Read `UPGRADING.md` before changing the firmware installation or upgrade
  procedures.
- Preserve existing custom functionality and compatibility with Marge's
  hardware and operating environment.
- Follow the existing Python coding conventions and keep changes focused.
- Update relevant documentation when changing firmware behavior, configuration,
  or installation procedures.
- Do not introduce upstream changes without reviewing their compatibility with
  the customized implementation.

## Testing and validation

- Prefer static analysis, syntax checks, and automated tests that do not
  interact with Marge.
- Never install, upgrade, or deploy modified firmware to Marge.
- Never execute `install.sh` or otherwise replace the currently installed
  firmware.
- Never reboot Marge or restart `rockpi-sata.service` as part of testing.
- Firmware installation and upgrade testing must always be performed manually
  by the user.
- Do not assume that successful static validation guarantees compatibility with
  the actual hardware.

## Remote access and operational safety

Any interaction with Marge requires explicit permission from the user before
executing remote commands. Follow the remote execution and permission
requirements in the root `AGENTS.md`.

When explicitly authorized, read-only inspection may be performed over SSH using
`marge.local` or `marge.enormous.co.ck`, when available.

Permitted inspection and validation may include:

- Checking RAID array status and health.
- Checking filesystem mount points and usage.
- Inspecting running processes.
- Reading service configuration and status.
- Inspecting installed firmware versions and files.

However:

- Never modify the installed firmware.
- Never unmount filesystems or modify RAID state.
- Never stop, restart, or reload services.
- Never reboot Marge.
- Never perform destructive or disruptive operations.

Pre-installation checks may be performed to help the user assess whether an
upgrade is safe, but they must remain non-invasive.

If an inspection reveals an unexpected or unsafe system state, report the
findings and let the user decide how to proceed.
