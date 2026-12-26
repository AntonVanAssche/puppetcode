# frozen_string_literal: true

require 'spec_helper'

describe 'profile::tailscale' do
  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_apt__source('tailscale')
      .with(
        location: 'https://pkgs.tailscale.com/stable/raspbian',
        repos: 'main',
        release: 'trixie',
        key: {
          'name' => 'tailscale.gpg',
          'source' => 'https://pkgs.tailscale.com/stable/raspbian/trixie.noarmor.gpg',
        },
      )
  }

  it { is_expected.to contain_package('tailscale').with(ensure: 'present') }
  it { is_expected.to contain_package('tailscale').that_requires('Apt::Source[tailscale]') }

  it { is_expected.to contain_service('tailscaled').with(ensure: 'running', enable: true, require: 'Package[tailscale]') }
  it { is_expected.to contain_service('tailscaled').that_notifies('Exec[run_tailscale_up]') }

  it {
    is_expected.to contain_exec('run_tailscale_up')
      .with(
        command: '/usr/bin/tailscale up --authkey test-auth-key',
        refreshonly: true,
        provider: 'shell',
        unless: 'test $(/usr/bin/tailscale status | wc -l) -gt 1',
      )
  }
  it { is_expected.to contain_exec('run_tailscale_up').that_requires('Service[tailscaled]') }

  it {
    is_expected.to contain_exec('tailscale_setting_accept-dns')
      .with(
        command: '/usr/bin/tailscale set --accept-dns=true',
        unless: '/usr/bin/test "$(/usr/bin/tailscale get accept-dns)" = \'true\'',
      )
  }
  it { is_expected.to contain_profile__tailscale__setting('accept-dns').that_requires('Service[tailscaled]') }

  it {
    is_expected.to contain_exec('tailscale_setting_advertise-exit-node')
      .with(
        command: '/usr/bin/tailscale set --advertise-exit-node=false',
        unless: '/usr/bin/test "$(/usr/bin/tailscale get advertise-exit-node)" = \'false\'',
      )
  }
  it { is_expected.to contain_profile__tailscale__setting('advertise-exit-node').that_requires('Service[tailscaled]') }

  context 'with accept_dns => false' do
    let(:params) do
      { 'accept_dns' => false }
    end

    it { is_expected.to contain_exec('tailscale_setting_accept-dns').with(command: '/usr/bin/tailscale set --accept-dns=false') }
  end

  context 'with exit_node => true' do
    let(:params) do
      { 'exit_node' => true }
    end

    it { is_expected.to contain_exec('tailscale_setting_advertise-exit-node').with(command: '/usr/bin/tailscale set --advertise-exit-node=true') }

    it { is_expected.to contain_file('/etc/sysctl.d/99-tailscale.conf').with(ensure: 'file', owner: 'root', group: 'root', mode: '0644') }
    it { is_expected.to contain_file('/etc/sysctl.d/99-tailscale.conf').with(content: %r{net.ipv4.ip_forward = 1}) }
    it { is_expected.to contain_file('/etc/sysctl.d/99-tailscale.conf').with(content: %r{net.ipv6.conf.all.forwarding = 1}) }
    it { is_expected.to contain_file('/etc/sysctl.d/99-tailscale.conf').that_notifies('Exec[apply_tailscale_sysctl]') }

    it { is_expected.to contain_exec('apply_tailscale_sysctl').with(command: '/usr/sbin/sysctl -p /etc/sysctl.d/99-tailscale.conf', refreshonly: true) }
  end
end
