# frozen_string_literal: true

require 'spec_helper'

describe 'profile::wittimr' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_vcsrepo('/opt/wittimr').with(source: 'https://github.com/AntonVanAssche/wittimr.git') }
  it { is_expected.to contain_exec('build-wittimr').with(creates: '/var/lib/containers/storage/overlay/wittimr') }
  it { is_expected.to contain_systemd__unit_file('wittimr.service').with(active: true, enable: true) }
end
