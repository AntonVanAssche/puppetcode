# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::firewall' do
  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_firewalld_zone('public')
      .with(
        ensure: 'present',
        target: 'default',
        masquerade: true,
        icmp_blocks: [],
        purge_rich_rules: true,
        purge_services: true,
        purge_ports: true,
      )
  }

  it {
    is_expected.to contain_firewalld_zone('drop')
      .with(
        ensure: 'present',
        target: '%%DROP%%',
        purge_rich_rules: true,
        purge_services: true,
        purge_ports: true,
      )
  }

  it { is_expected.to contain_firewalld_service('ssh').with(ensure: 'present', zone: 'public') }
  it { is_expected.to contain_firewalld_port('8080/tcp').with(ensure: 'present', zone: 'public') }
end
