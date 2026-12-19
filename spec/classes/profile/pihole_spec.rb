# frozen_string_literal: true

require 'spec_helper'

describe 'profile::pihole' do
  include_context 'container account lookups'

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_group('pihole').with(ensure: 'present', system: true) }
  it { is_expected.to contain_user('pihole').with(system: true) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(active: true, enable: true) }
  it { is_expected.to contain_firewalld_service('dns').with(zone: 'public') }
  it { is_expected.to contain_service('systemd-resolved').with(ensure: 'running', enable: true) }

  it do
    is_expected.to contain_file_line('disable_dns_stub').with(
      path: '/etc/systemd/resolved.conf',
      line: 'DNSStubListener=no',
      match: '^#?DNSStubListener=yes',
    )
  end

  it do
    is_expected.to contain_file('/etc/resolv.conf').with(
      ensure: 'link',
      target: '/run/systemd/resolve/resolv.conf',
    )
  end

  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/pihole').with(ensure: 'directory', owner: 'pihole', group: 'pihole', mode: '0755') }
  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/dnsmasq.d').with(ensure: 'directory', owner: 'pihole', group: 'pihole', mode: '0755') }
end
