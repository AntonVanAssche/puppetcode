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
        command: '/usr/bin/tailscale up --authkey test-auth-key --accept-dns=true',
        refreshonly: true,
        provider: 'shell',
        unless: 'test $(/usr/bin/tailscale status | wc -l) -gt 1',
      )
  }
  it { is_expected.to contain_exec('run_tailscale_up').that_requires('Service[tailscaled]') }

  context 'with accept_dns => false' do
    let(:params) do
      { 'accept_dns' => false }
    end

    it { is_expected.to contain_exec('run_tailscale_up').with(command: '/usr/bin/tailscale up --authkey test-auth-key --accept-dns=false') }
  end
end
