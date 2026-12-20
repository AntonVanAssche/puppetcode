# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::packages' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_package('curl').with(ensure: 'present') }

  it { is_expected.to contain_file('/etc/puppetcode').with(ensure: 'directory', owner: 'root', group: 'root', mode: '0755') }
  it { is_expected.to contain_file('/etc/puppetcode/pinned-packages').with(ensure: 'file', owner: 'root', group: 'root', mode: '0644') }
  it { is_expected.to contain_file('/etc/puppetcode/pinned-packages').with(content: %r{grafana}) }

  it { is_expected.to contain_package('nano').with(ensure: 'absent') }
  it { is_expected.to contain_package('nano').that_notifies('Exec[apt-update]') }

  it { is_expected.to contain_exec('apt-update').with(command: '/usr/bin/apt update', refreshonly: true) }
  it { is_expected.to contain_exec('apt-auto-remove').with(command: '/usr/bin/apt autoremove --purge -y', refreshonly: true) }
end
