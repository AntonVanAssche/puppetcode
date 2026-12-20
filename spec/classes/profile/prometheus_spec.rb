# frozen_string_literal: true

require 'spec_helper'

describe 'profile::prometheus' do
  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_class('prometheus::server')
      .with(
        version: '3.17.0',
        user: 'prometheus',
        group: 'prometheus',
        shared_dir: '/usr/share/prometheus',
        localstorage: '/var/lib/prometheus/data',
        global_config: {
          'scrape_interval' => '15s',
          'evaluation_interval' => '15s',
        },
        scrape_configs: [
          {
            'job_name' => 'test-node-exporter',
            'static_configs' => [
              {
                'targets' => ['metrics.test.invalid:9100'],
              },
            ],
          },
        ],
        alerts: {
          'groups' => [
            {
              'name' => 'TestAlerts',
              'rules' => [
                {
                  'alert' => 'TestHostDown',
                  'expr' => 'up == 0',
                  'labels' => {
                    'severity' => 'test',
                  },
                },
              ],
            },
          ],
        },
        alertmanagers_config: [
          {
            'static_configs' => [
              {
                'targets' => ['alertmanager.test.invalid:9093'],
              },
            ],
          },
        ],
      )
  }

  it {
    is_expected.to contain_file('/etc/prometheus/alerts.yml')
      .with(
        ensure: 'file',
        owner: 'prometheus',
        group: 'prometheus',
        mode: '0644',
        content: 'puppet:///modules/profile/prometheus/alerts.yml',
      )
  }

  it {
    is_expected.to contain_firewalld_port('prometheus')
      .with(
        ensure: 'present',
        zone: 'public',
        port: 9090,
        protocol: 'tcp',
      )
  }
end
