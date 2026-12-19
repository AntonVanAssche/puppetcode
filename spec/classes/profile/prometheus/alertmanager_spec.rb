# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus::alertmanager' do
  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_file('/etc/alertmanager/templates')
      .with(
        ensure: 'directory',
        owner: 'alertmanager',
        group: 'alertmanager',
        mode: '0750',
      )
  }

  it {
    is_expected.to contain_class('prometheus::alertmanager')
      .with(
        version: '0.35.1',
        user: 'alertmanager',
        group: 'alertmanager',
        storage_path: '/var/lib/prometheus/alertmanager',
        validate_config: true,
        route: {
          'group_by' => ['alertname', 'job'],
          'group_wait' => '1m',
          'group_interval' => '5m',
          'repeat_interval' => '24h',
          'receiver' => 'discord',
        },
        receivers: [
          {
            'name' => 'discord',
            'discord_configs' => [
              {
                'send_resolved' => true,
                'webhook_url' => 'https://discord.example.invalid/api/webhooks/test',
              },
            ],
          },
        ],
      )
  }

  it { is_expected.to contain_firewalld_port('alertmanager').with(ensure: 'present', zone: 'public', port: 9093, protocol: 'tcp') }
end
