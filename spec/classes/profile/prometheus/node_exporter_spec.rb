# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus::node_exporter' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('prometheus::node_exporter').with(version: '1.13.1', user: 'node_exporter', group: 'node_exporter') }
  it { is_expected.to contain_firewalld_port('node_exporter').with(ensure: 'present', zone: 'public', port: 9100, protocol: 'tcp') }
end
