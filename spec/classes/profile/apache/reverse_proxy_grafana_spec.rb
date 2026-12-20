# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_grafana' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }

  it {
    is_expected.to contain_apache__vhost('grafana.enormous.co.ck_non-ssl')
      .with(
        servername: 'grafana.enormous.co.ck',
        port: 80,
        redirect_status: 'permanent',
        redirect_dest: 'https://grafana.enormous.co.ck/',
      )
  }

  it {
    is_expected.to contain_apache__vhost('grafana.enormous.co.ck_ssl')
      .with(
        ensure: 'present',
        servername: 'grafana.enormous.co.ck',
        proxy_dest: 'http://localhost:3000',
        proxy_preserve_host: true,
        proxy_requests: false,
        docroot: '/var/www/html',
        port: 443,
        ssl: true,
      )
  }
end
