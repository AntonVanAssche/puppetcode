# frozen_string_literal: true

require 'spec_helper'

describe 'profile::tailscale::setting' do
  let(:title) { 'accept-dns' }
  let(:params) do
    { 'value' => true }
  end

  it { is_expected.to compile.with_all_deps }
  it {
    is_expected.to contain_exec('tailscale_setting_accept-dns')
      .with(
        command: '/usr/bin/tailscale set --accept-dns=true',
        unless: '/usr/bin/test "$(/usr/bin/tailscale get accept-dns)" = \'true\'',
      )
  }
end
