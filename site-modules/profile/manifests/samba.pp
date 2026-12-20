# @summary Configure Samba
#
# @example Basic usage.
#   class { 'profile::samba':
#     group => 'alice',
#     user  => 'alice',
#   }
#
# @param group
#   The group used for the Samba share.
# @param user
#   The user used for the Samba share.
#
class profile::samba (
  String[1] $group,
  String[1] $user,
) {
  ensure_resource('group', $group, { ensure => present })
  ensure_resource('user', $user, { ensure => present })

  file { '/mnt/nas':
    ensure  => directory,
    owner   => $user,
    group   => $group,
    mode    => '0755',
    require => User[$user],
  }

  class { 'samba':
    workgroup           => 'COCK',
    netbios_name        => $facts['networking']['hostname'],
    server_string       => "Samba Server on ${facts['networking']['hostname']}",
    interfaces          => [$facts['networking']['ip']],
    hosts_deny          => [],
    local_master        => false,
    domain_master       => false,
    log_file            => '/var/log/samba/log.%I-%M',
    security            => 'user',
    shares              => {
      'printers' => {
        ensure => absent,
      },
      'print$'   => {
        ensure => absent,
      },
      'homes' => {
        comment    => 'Home Directories',
        path       => '/home',
        browseable => false,
        writable   => true,
      },
      'nas'   => {
        comment        => 'Nas Share',
        path           => '/mnt/nas',
        directory_mask => '0755',
        create_mask    => '0644',
        browseable     => true,
        writable       => true,
      },
    },
  }

  firewalld_service { 'samba':
    ensure => present,
    zone   => 'public',
  }
}
