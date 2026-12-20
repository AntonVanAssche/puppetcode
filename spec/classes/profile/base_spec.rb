# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::base::packages') }
  it { is_expected.to contain_class('profile::base::users') }
  it { is_expected.to contain_class('profile::base::sudo') }
  it { is_expected.to contain_class('profile::base::ssh') }
  it { is_expected.to contain_class('profile::base::firewall') }
  it { is_expected.to contain_class('profile::base::fail2ban') }
  it { is_expected.to contain_class('profile::prometheus::node_exporter') }
  it { is_expected.to contain_class('profile::tailscale') }

  it { is_expected.to contain_service('puppetcode_apply.timer').with(ensure: 'running', enable: true) }
  it { is_expected.to contain_service('puppetcode_upgrade.timer').with(ensure: 'running', enable: true) }
end
