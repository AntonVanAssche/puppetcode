# @summary Manage a Tailscale preference
#
# @param value
#   Desired value of the preference.
#
define profile::tailscale::setting (
  Boolean $value,
) {
  if $title !~ /\A[a-z0-9-]+\z/ {
    fail("Invalid Tailscale setting name: ${title}")
  }

  exec { "tailscale_setting_${title}":
    command => "/usr/bin/tailscale set --${title}=${value}",
    unless  => "/usr/bin/test \"$(/usr/bin/tailscale get ${title})\" = '${value}'",
  }
}
