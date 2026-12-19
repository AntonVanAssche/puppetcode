# frozen_string_literal: true

require 'spec_helper'

describe 'role::homer' do
  include_context 'container account lookups'

  let(:trusted_facts) { { 'certname' => 'homer' } }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::emby') }
  it { is_expected.to contain_class('profile::grafana') }
  it { is_expected.to contain_class('profile::prometheus::alertmanager') }
  it { is_expected.to contain_class('profile::wittimr') }
end
