# frozen_string_literal: true

require 'spec_helper'

describe 'profile::tailscale' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apt__source('tailscale').with(
      location: 'https://pkgs.tailscale.com/stable/raspbian',
      repos: 'main',
    )
  end

  it { is_expected.to contain_package('tailscale').with(ensure: 'present') }
  it { is_expected.to contain_service('tailscaled').with(ensure: 'running', enable: true) }

  it do
    is_expected.to contain_exec('run_tailscale_up').with(
      command: '/usr/bin/tailscale up --authkey test-auth-key --accept-dns=true',
      refreshonly: true,
    )
  end
end
