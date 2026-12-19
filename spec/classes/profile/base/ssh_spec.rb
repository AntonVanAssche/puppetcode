# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::ssh' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_service('sshd').with(
      ensure: 'running',
      enable: true,
    )
  end

  it do
    is_expected.to contain_file('/etc/banner').with(
      owner: 'root',
      group: 'root',
      mode: '0644',
      source: 'puppet:///modules/profile/base/banner',
    )
  end
end
