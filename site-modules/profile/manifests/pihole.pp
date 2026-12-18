# @summary Installs and configures Pi-hole.
#
# @example Basic usage.
#   class { 'profile::pihole':
#     password => 'mysecret',
#   }
#
# @param password
#   Password for the Pi-hole web interface.
# @param a_records
#   Hash of IPv4 A records to create.
#   The hash key is the hostname and the value is its IPv4 address.
# @param cnames
#   Hash of CNAME records to create.
#   The hash key is the alias (CNAME) and the value is the canonical hostname it points to.
# @param image
#   Container image to run.
# @param upstreams
#   List of upstream DNS servers to use.
#   127.0.0.1#53 is always included as the first upstream.
#
class profile::pihole (
  String[1] $password,
  Hash[Stdlib::Fqdn, Stdlib::IP::Address::V4] $a_records = {},
  Hash[Stdlib::Fqdn, Stdlib::Fqdn] $cnames = {},
  String[1] $image = 'docker.io/pihole/pihole',
  Array[Stdlib::IP::Address::V4] $upstreams = ['9.9.9.9', '149.112.112.112'],
) {
  include profile::podman

  $user = 'pihole'
  $group = 'pihole'

  group { $group:
    ensure => present,
    system => true,
  }

  user { $user:
    ensure  => present,
    system  => true,
    require => Group[$group],
  }

  file_line { 'disable_dns_stub':
    path   => '/etc/systemd/resolved.conf',
    line   => 'DNSStubListener=no',
    match  => '^#?DNSStubListener=yes',
    notify => Service['systemd-resolved'],
    before => Systemd::Unit_file['pihole.service'],
  }

  file { '/etc/resolv.conf':
    ensure => link,
    target => '/run/systemd/resolve/resolv.conf',
    notify => Service['systemd-resolved'],
  }

  file {
    default:
      ensure => directory,
      owner  => $user,
      group  => $group,
      mode   => '0755',
    ;
    '/var/lib/podman/volumes/configs/pihole':
    ;
    '/var/lib/podman/volumes/configs/dnsmasq.d':
    ;
  }

  service { 'systemd-resolved':
    ensure  => running,
    enable  => true,
    restart => true,
    require => File['/etc/resolv.conf'],
  }

  systemd::unit_file { 'pihole.service':
    ensure  => present,
    active  => true,
    enable  => true,
    mode    => '0600', # Unit includes the web password.
    content => template('profile/pihole/service.erb'),
  }

  firewalld_service { 'dns':
    ensure => present,
    zone   => 'public',
  }
}
