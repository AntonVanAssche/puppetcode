# frozen_string_literal: true

require 'spec_helper'

describe 'profile::samba' do
  let(:trusted_facts) { { 'certname' => 'marge' } }
  let(:pre_condition) { 'include profile::base::users' }

  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_file('/mnt/nas').with(
      owner: 'homer',
      group: 'homer',
    )
  end
  it { is_expected.to contain_class('samba').with(netbios_name: 'homer') }
  it { is_expected.to contain_firewalld_service('samba').with(zone: 'public') }
end
