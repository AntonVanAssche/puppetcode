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

## Apply configuration changes

The service can reload `/etc/rockpi-sata.conf` without restarting or
interrupting SATA power:

```sh
sudo systemctl reload rockpi-sata.service
```

Puppet can notify a refresh-only command after updating the config file:

```puppet
exec { 'reload-rockpi-sata-config':
  command     => '/bin/systemctl reload rockpi-sata.service',
  refreshonly => true,
}

file_line { 'rockpi-sata-oled-rotation':
  path   => '/etc/rockpi-sata.conf',
  match  => '^rotate\s*=.*$',
  line   => 'rotate = true',
  notify => Exec['reload-rockpi-sata-config'],
}
```

Invalid configuration is logged and the current settings remain active.
Changes to GPIO environment settings or boot overlays are not part of this
runtime configuration and still require service restart or reboot.
