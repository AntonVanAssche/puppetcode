# frozen_string_literal: true

require 'spec_helper'

describe 'profile::grafana' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('grafana').with(version: '13.4.0') }
  it { is_expected.to contain_firewalld_port('grafana').with(port: 3000, protocol: 'tcp') }
end
