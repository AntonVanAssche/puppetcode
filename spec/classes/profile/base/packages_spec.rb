# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::packages' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_file('/etc/puppetcode').with(
      ensure: 'directory',
      owner: 'root',
      group: 'root',
      mode: '0755',
    )
  end

  it do
    is_expected.to contain_file('/etc/puppetcode/pinned-packages').with(
      ensure: 'file',
      content: "grafana\nprometheus",
    )
  end

  it do
    is_expected.to contain_package('curl').with(
      ensure: 'present'
    )
  end

  it { is_expected.to contain_package('at').with(ensure: 'present') }
  it { is_expected.to contain_package('bash-completion').with(ensure: 'present') }
  it { is_expected.to contain_package('bzip2').with(ensure: 'present') }
  it { is_expected.to contain_package('firewalld').with(ensure: 'present') }
  it { is_expected.to contain_package('git').with(ensure: 'present') }
  it { is_expected.to contain_package('htop').with(ensure: 'present') }
  it { is_expected.to contain_package('jq').with(ensure: 'present') }
  it { is_expected.to contain_package('openssh-server').with(ensure: 'present') }
  it { is_expected.to contain_package('patch').with(ensure: 'present') }
  it { is_expected.to contain_package('rsync').with(ensure: 'present') }
  it { is_expected.to contain_package('tcpdump').with(ensure: 'present') }
  it { is_expected.to contain_package('tmux').with(ensure: 'present') }
  it { is_expected.to contain_package('traceroute').with(ensure: 'present') }
  it { is_expected.to contain_package('tree').with(ensure: 'present') }
  it { is_expected.to contain_package('unzip').with(ensure: 'present') }
  it { is_expected.to contain_package('vim').with(ensure: 'present') }
  it { is_expected.to contain_package('zip').with(ensure: 'present') }

  it do
    is_expected.to contain_exec('apt-update').with(
      command: '/usr/bin/apt update',
      refreshonly: true,
    )
  end

  it do
    is_expected.to contain_exec('apt-auto-remove').with(
      command: '/usr/bin/apt autoremove --purge -y',
      refreshonly: true,
    )
  end
end
