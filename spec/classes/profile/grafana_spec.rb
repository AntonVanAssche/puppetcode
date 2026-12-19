# frozen_string_literal: true

require 'spec_helper'

describe 'profile::grafana' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_class('grafana')
      .with(
        version: '13.4.0',
        manage_package_repo: true,
        provisioning_datasources: {
          'apiVersion' => 1,
          'datasources' => [
            {
              'name' => 'Prometheus',
              'uid' => 'prometheus',
              'type' => 'prometheus',
              'access' => 'proxy',
              'url' => 'http://localhost:9090',
            },
            {
              'name' => 'Alertmanager',
              'type' => 'alertmanager',
              'url' => 'http://localhost:9093',
            },
          ],
        },
        provisioning_dashboards: {
          'apiVersion' => 1,
          'providors' => [
            {
              'name' => 'dashboards',
              'orgId' => 1,
              'folder' => '',
              'type' => 'file',
              'disableDeletion' => false,
              'editable' => true,
              'options' => {
                'path' => '/var/lib/grafana/dashboards',
                'foldersFromFilesStructure' => true,
              },
            },
          ],
        },
      )
  }
  it { is_expected.to contain_class('profile::apache::reverse_proxy_grafana') }

  it {
    is_expected.to contain_file('/var/lib/grafana/dashboards')
      .with(
        ensure: 'directory',
        owner: 'grafana',
        group: 'grafana',
        mode: '0750',
        recurse: true,
        purge: true,
        source: 'puppet:///modules/profile/grafana/dashboards',
        sourceselect: 'all',
      )
  }

  it {
    is_expected.to contain_firewalld_port('grafana')
      .with(
        ensure: 'present',
        zone: 'public',
        port: 3000,
        protocol: 'tcp',
      )
  }
end
