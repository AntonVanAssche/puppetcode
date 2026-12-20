# frozen_string_literal: true

require 'spec_helper'

describe 'profile::mdadm' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_package('mdadm').with(ensure: 'present') }
  it {
    is_expected.to contain_systemd__dropin_file('mdcheck_start.timer')
      .with(
        ensure: 'present',
        filename: 'override.conf',
        unit: 'mdcheck_start.timer',
        notify_service: false,
        daemon_reload: true,
      )
  }
end
