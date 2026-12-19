# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus::alertmanager' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_file('/etc/alertmanager/templates').with(
      ensure: 'directory',
      owner: 'alertmanager',
      group: 'alertmanager',
      mode: '0750',
    )
  end

  it { is_expected.to contain_class('prometheus::alertmanager').with(version: '0.35.1') }
  it { is_expected.to contain_firewalld_port('alertmanager').with(port: 9093, protocol: 'tcp') }
end
