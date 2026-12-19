# frozen_string_literal: true

require 'spec_helper'

describe 'profile::wittimr' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::podman') }
  it { is_expected.to contain_class('profile::apache::reverse_proxy_wittimr') }

  it { is_expected.to contain_vcsrepo('/opt/wittimr').with(ensure: 'present', provider: 'git', source: 'https://github.com/AntonVanAssche/wittimr.git') }
  it { is_expected.to contain_vcsrepo('/opt/wittimr').that_notifies('Exec[build-wittimr]') }

  it {
    is_expected.to contain_exec('build-wittimr')
      .with(
        command: '/usr/bin/podman build -t localhost/wittimr:latest /opt/wittimr',
        unless: '/usr/bin/podman images | grep -q wittimr',
        creates: '/var/lib/containers/storage/overlay/wittimr',
      )
  }
  it { is_expected.to contain_exec('build-wittimr').that_requires('Vcsrepo[/opt/wittimr]') }

  it {
    is_expected.to contain_systemd__unit_file('wittimr.service')
      .with(
        ensure: 'present',
        owner: 'root',
        group: 'root',
        mode: '0644',
        active: true,
        enable: true,
      )
  }
  it { is_expected.to contain_systemd__unit_file('wittimr.service').that_requires('Exec[build-wittimr]') }
end
