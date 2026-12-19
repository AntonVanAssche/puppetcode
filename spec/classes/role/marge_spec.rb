# frozen_string_literal: true

require 'spec_helper'

describe 'role::marge' do
  include_context 'container account lookups'

  let(:trusted_facts) { { 'certname' => 'marge' } }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::samba') }
  it { is_expected.to contain_class('profile::pihole') }
  it { is_expected.to contain_class('profile::mdadm') }
end
