# frozen_string_literal: true

require 'spec_helper'

describe 'profile::pihole' do
  include_context 'container account lookups'

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_group('pihole').with(ensure: 'present', system: true) }
  it { is_expected.to contain_user('pihole').with(ensure: 'present', system: true) }

  it {
    is_expected.to contain_file_line('disable_dns_stub')
      .with(
        path: '/etc/systemd/resolved.conf',
        line: 'DNSStubListener=no',
        match: '^#?DNSStubListener=yes',
      )
  }
  it { is_expected.to contain_file_line('disable_dns_stub').that_notifies('Service[systemd-resolved]') }
  it { is_expected.to contain_file_line('disable_dns_stub').that_comes_before('Systemd::Unit_file[pihole.service]') }

  it { is_expected.to contain_file('/etc/resolv.conf').with(ensure: 'link', target: '/run/systemd/resolve/resolv.conf', notify: 'Service[systemd-resolved]') }
  it { is_expected.to contain_file('/etc/resolv.conf').that_notifies('Service[systemd-resolved]') }

  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/pihole').with(ensure: 'directory', owner: 'pihole', group: 'pihole', mode: '0755') }
  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/dnsmasq.d').with(ensure: 'directory', owner: 'pihole', group: 'pihole', mode: '0755') }

  it { is_expected.to contain_service('systemd-resolved').with(ensure: 'running', enable: true, restart: true) }
  it { is_expected.to contain_service('systemd-resolved').that_requires('File[/etc/resolv.conf]') }

  it { is_expected.to contain_systemd__unit_file('pihole.service').with(ensure: 'present', active: true, enable: true, mode: '0600') }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env PIHOLE_UID=1001}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env PIHOLE_GID=1001}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env VIRTUAL_HOST=homer.enormous.co.ck}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env FTLCONF_webserver_api_password=test-pihole-password}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env FTLCONF_dns_upstreams="127.0.0.1#53;9.9.9.9;149.112.112.112"}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--network host}) }
  it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{docker.io/pihole/pihole}) }

  it { is_expected.to contain_firewalld_service('dns').with(ensure: 'present', zone: 'public') }

  context 'with a_records' do
    let(:params) do
      { 'a_records' => { 'test.enormous.co.ck': '192.0.2.10' } }
    end

    it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env FTLCONF_dns_hosts="192.0.2.10 test.enormous.co.ck"}) }
  end

  context 'with cnames' do
    let(:params) do
      { 'cnames' => { 'alias.test.enormous.co.ck': 'test.enormous.co.ck' } }
    end

    it { is_expected.to contain_systemd__unit_file('pihole.service').with(content: %r{--env FTLCONF_dns_cnameRecords="alias.test.enormous.co.ck, test.enormous.co.ck"}) }
  end
end
