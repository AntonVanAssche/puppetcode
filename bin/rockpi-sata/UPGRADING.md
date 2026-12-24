# Upgrade Rock Pi SATA firmware

Run the installer from the updated Puppetcode checkout on the Raspberry Pi 4:

```sh
git pull
cd bin/rockpi-sata
sudo ./install.sh
sudo reboot
```

Before upgrading, unmount all filesystems on the SATA drives. The installer
stops the existing `rockpi-sata.service`, whose old shutdown action switches
off the SATA ports. The installer checks for mounted filesystems anywhere
under `/dev/sda`-`/dev/sdd` (including RAID and device-mapper volumes) and
aborts if it finds any.

Before changing the installed files, the installer saves the existing
firmware, systemd unit, and boot configuration under
`/var/backups/rockpi-sata/`. It records the most recent backup in that
directory's `latest` file.

The upgrade keeps `/etc/rockpi-sata.conf` and `/etc/rockpi-sata.env` if they
already exist, replaces the installed scripts and systemd unit, and updates
the Python dependencies in an isolated virtual environment. It does not
remove the old system-wide Python packages or `pigpio`; they are no longer
used by the updated service.

The installer enables I2C, the 1-Wire temperature sensor, and PWM in the
Raspberry Pi boot configuration. A reboot is required before the new fan
control and OLED setup can run. After reboot, check the service with:

```sh
systemctl status rockpi-sata.service
journalctl -u rockpi-sata.service -b
```

## Roll back

Unmount the SATA filesystems, then run the rollback script from this checkout:

```sh
sudo ./rollback.sh
sudo reboot
```

It restores the firmware, service unit, and saved boot configuration from the
most recent backup. To select an earlier backup, pass its full path under
`/var/backups/rockpi-sata/`. The rollback leaves the isolated virtual
environment and newly installed system packages in place; the restored
firmware does not use them.
