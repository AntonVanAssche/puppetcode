# @summary Install and configure Tailscale
#
# @param authkey
#   Authentication key for Tailscale.
# @param accept_dns
#   Allow Tailscale to manage /etc/resolv.conf.
#   @see https://tailscale.com/kb/1235/resolv-conf
# @param exit_node
#   Whether to configure this node as an exit node.
#   @see https://tailscale.com/docs/features/exit-nodes/configure
#
# example Basic usage.
#   include profile::tailscale
#
class profile::tailscale (
  String[1]  $authkey,
  Boolean    $accept_dns = true,
  Boolean    $exit_node  = false,
) {
  apt::source { 'tailscale':
    location => 'https://pkgs.tailscale.com/stable/raspbian',
    repos    => 'main',
    release  => $facts['os']['distro']['codename'],
    key      => {
      'name'   => 'tailscale.gpg',
      'source' => "https://pkgs.tailscale.com/stable/raspbian/${facts['os']['distro']['codename']}.noarmor.gpg",
    },
  }

  package { 'tailscale':
    ensure  => present,
    require => Apt::Source['tailscale'],
  }

  service { 'tailscaled':
    ensure  => 'running',
    enable  => true,
    require => Package['tailscale'],
    notify  => Exec['run_tailscale_up'],
  }

  if $exit_node {
    file { '/etc/sysctl.d/99-tailscale.conf':
      ensure  => file,
      owner   => 'root',
      group   => 'root',
      mode    => '0644',
      content => file('profile/tailscale/sysctl.conf'),
      notify  => Exec['apply_tailscale_sysctl'],
    }

    exec { 'apply_tailscale_sysctl':
      command     => '/usr/sbin/sysctl -p /etc/sysctl.d/99-tailscale.conf',
      refreshonly => true,
    }
  }

  profile::tailscale::setting {
    default:
      require => Service['tailscaled'],
    ;
    'accept-dns':
      value => $accept_dns,
    ;
    'advertise-exit-node':
      value => $exit_node,
    ;
  }

  exec { 'run_tailscale_up':
    command     => "/usr/bin/tailscale up --authkey ${authkey}",
    provider    => 'shell',
    refreshonly => true,
    unless      => 'test $(/usr/bin/tailscale status | wc -l) -gt 1',
    require     => Service['tailscaled'],
  }

  Exec['run_tailscale_up'] -> Profile::Tailscale::Setting['accept-dns'] -> Profile::Tailscale::Setting['advertise-exit-node']
}
