# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::sudo' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('sudo') }
  it { is_expected.to contain_sudo__conf('base').with(ensure: 'present', priority: 10, content: ['%sudo ALL=(ALL) ALL']) }
  it { is_expected.to contain_sudo__conf('nopasswd').with(ensure: 'present', priority: 40, content: ['%sudo ALL=(ALL) NOPASSWD: /usr/bin/systemctl reboot']) }
end
