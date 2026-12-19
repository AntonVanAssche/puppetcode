# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('prometheus::server').with(version: '3.17.0') }
  it { is_expected.to contain_file('/etc/prometheus/alerts.yml').with(ensure: 'file', owner: 'prometheus', group: 'prometheus', mode: '0644') }
  it { is_expected.to contain_firewalld_port('prometheus').with(port: 9090, protocol: 'tcp') }
end
