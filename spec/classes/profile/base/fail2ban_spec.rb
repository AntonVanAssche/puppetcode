# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::fail2ban' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_class('fail2ban').with(
      package_ensure: 'present',
    )
  end
end
