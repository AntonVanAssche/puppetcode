# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus::node_exporter' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('prometheus::node_exporter').with(version: '1.13.1') }
  it { is_expected.to contain_firewalld_port('node_exporter').with(port: 9100, protocol: 'tcp') }
end
