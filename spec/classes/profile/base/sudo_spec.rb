# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::sudo' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_sudo__conf('base').with(
      priority: 10,
      content: ['%sudo ALL=(ALL) ALL'],
    )
  end

  it do
    is_expected.to contain_sudo__conf('nopasswd').with(
      priority: 40,
      content: ['%sudo ALL=(ALL) NOPASSWD: /usr/bin/systemctl reboot'],
    )
  end
end
