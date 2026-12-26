# @summary Configure Rock Pi SATA firmware settings
#
# @example Basic usage.
#   include profile::rockpi_sata
#
# @param config
#   Hash of configuration options to be written to /etc/rockpi-sata.conf.
#   The keys and values in this hash will be used to populate the configuration file.
#
class profile::rockpi_sata (
  Hash $config = {},
) {
  file { '/etc/rockpi-sata.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => epp('profile/rockpi_sata/config.ini.epp', {
      'config' => $config,
    }),
    notify  => Exec['rockpi_sata_config_reload'],
  }

  exec { 'rockpi_sata_config_reload':
    command     => '/usr/bin/systemctl reload rockpi-sata.service',
    refreshonly => true,
    onlyif      => '/usr/bin/systemctl is-active --quiet rockpi-sata.service',
  }
}
