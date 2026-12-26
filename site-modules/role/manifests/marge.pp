class role::marge {
  include profile::base
  include profile::samba
  include profile::pihole
  include profile::mdadm
  include profile::rockpi_sata
}
