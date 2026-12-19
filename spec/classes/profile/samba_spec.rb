# frozen_string_literal: true

require 'spec_helper'

describe 'profile::samba' do
  let(:pre_condition) { 'include profile::base::users' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_file('/mnt/nas').with(ensure: 'directory', owner: 'homer', group: 'homer', mode: '0755') }
  it { is_expected.to contain_file('/mnt/nas').that_requires('User[homer]') }

  it {
    is_expected.to contain_class('samba')
      .with(
        workgroup: 'COCK',
        netbios_name: 'homer',
        server_string: 'Samba Server on homer',
        interfaces: ['192.0.2.1'],
        hosts_deny: [],
        local_master: false,
        domain_master: false,
        log_file: '/var/log/samba/log.%I-%M',
        security: 'user',
        shares: {
          'printers' => {
            'ensure' => 'absent',
          },
          'print$' => {
            'ensure' => 'absent',
          },
          'homes' => {
            'comment' => 'Home Directories',
            'path' => '/home',
            'browseable' => false,
            'writable' => true,
          },
          'nas' => {
            'comment' => 'Nas Share',
            'path' => '/mnt/nas',
            'directory_mask' => '0755',
            'create_mask' => '0644',
            'browseable' => true,
            'writable' => true,
          },
        },
      )
  }

  it { is_expected.to contain_firewalld_service('samba').with(ensure: 'present', zone: 'public') }
end
