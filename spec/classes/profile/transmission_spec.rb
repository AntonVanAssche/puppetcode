# frozen_string_literal: true

require 'spec_helper'

describe 'profile::transmission' do
  include_context 'container account lookups'

  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::podman') }
  it { is_expected.to contain_class('profile::apache::reverse_proxy_transmission') }

  it { is_expected.to contain_group('transmission').with(ensure: 'present', system: true) }
  it { is_expected.to contain_user('transmission').with(ensure: 'present', system: true) }

  it { is_expected.to contain_file('/mnt/transmission/downloads').with(ensure: 'directory', owner: 'transmission', group: 'transmission', mode: '0755') }
  it { is_expected.to contain_file('/mnt/transmission/watch').with(ensure: 'directory', owner: 'transmission', group: 'transmission', mode: '0755') }
  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/transmission/config').with(ensure: 'directory', owner: 'transmission', group: 'transmission', mode: '0755') }

  it {
    is_expected.to contain_systemd__unit_file('transmission.service')
      .with(
        ensure: 'present',
        owner: 'transmission',
        group: 'transmission',
        mode: '0644',
        active: true,
        enable: true
      )
  }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--env PUID=1002}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--env PGID=1002}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--env TZ=Europe/Brussels}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--volume=/var/lib/podman/volumes/configs/transmission/config:/config:Z}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--volume=/mnt/transmission/downloads:/downloads:Z}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--volume=/mnt/transmission/watch:/watch:Z}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--publish=9091:9091/tcp}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--publish=51413:51413/tcp}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{--publish=51413:51413/udp}) }
  it { is_expected.to contain_systemd__unit_file('transmission.service').with(content: %r{lscr.io/linuxserver/transmission}) }

  it { is_expected.to contain_firewalld_port('9091/tcp').with(ensure: 'present', zone: 'public', port: '9091', protocol: 'tcp') }
  it { is_expected.to contain_firewalld_port('51413/tcp').with(ensure: 'present', zone: 'public', port: '51413', protocol: 'tcp') }
  it { is_expected.to contain_firewalld_port('51413/udp').with(ensure: 'present', zone: 'public', port: '51413', protocol: 'udp') }
end
