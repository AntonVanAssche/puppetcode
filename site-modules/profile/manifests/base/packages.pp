# @summary Install default packages and set some package resource defaults.
#
# @example Install default packages.
#   include profile::base
#
# @param install
#   Array of packages that should be installed.
# @param pinned
#   Array of packages that should be pinned to their current version.
#   These packages will be listed in /etc/puppetcode/pinned-packages and
#   will not be upgraded by the os-upgrade.sh script.
# @param uninstall
#   Array of packages that shouldn't be installed.
#
class profile::base::packages (
  Array[String[1]]  $install    = [],
  Array[String[1]]  $pinned     = [],
  Array[String[1]]  $uninstall  = [],
) {
  $install.each |$_package| {
    package { $_package:
      ensure => present,
    }
  }

  file { '/etc/puppetcode':
    ensure => directory,
    owner  => 'root',
    group  => 'root',
    mode   => '0755',
  }

  file { '/etc/puppetcode/pinned-packages':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => join($pinned, "\n") + "\n",
    require => File['/etc/puppetcode'],
  }

  if $uninstall {
    $uninstall.each |$_package| {
      package { $_package:
        ensure => absent,
        notify => Exec['apt-update'],
      }
    }
  }

  exec { 'apt-update':
    command     => '/usr/bin/apt update',
    refreshonly => true,
  }

  exec { 'apt-auto-remove':
    command     => '/usr/bin/apt autoremove --purge -y',
    refreshonly => true,
  }
}
