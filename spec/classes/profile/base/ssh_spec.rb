# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::ssh' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_service('sshd').with(ensure: 'running', enable: true) }

  it {
    is_expected.to contain_file('/etc/banner')
      .with(
        ensure: 'file',
        owner: 'root',
        group: 'root',
        mode: '0644',
        source: 'puppet:///modules/profile/base/banner',
      )
  }

  it {
    is_expected.to contain_class('ssh::server')
      .with(
        storeconfigs_enabled: false,
        options: {
          'Banner' => '/etc/banner',
          'Match User www-data' => {
            'ChrootDirectory' => '%h',
            'ForceCommand' => 'internal-sftp',
            'PasswordAuthentication' => 'yes',
            'AllowTcpForwarding' => 'no',
            'X11Forwarding' => 'yes',
          },
          'PasswordAuthentication' => 'yes',
          'UsePAM' => 'yes',
          'PermitRootLogin' => 'no',
          'Port' => [
            22,
            2222,
          ],
        },
      )
  }
end
