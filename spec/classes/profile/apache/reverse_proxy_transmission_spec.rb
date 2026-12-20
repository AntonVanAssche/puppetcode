# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_transmission' do
  include_context 'container account lookups'

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }
  it { is_expected.to contain_class('profile::transmission') }

  it {
    is_expected.to contain_apache__vhost('transmission.enormous.co.ck_non-ssl')
      .with(
        servername: 'transmission.enormous.co.ck',
        port: 80,
        redirect_status: 'permanent',
        redirect_dest: 'https://transmission.enormous.co.ck/',
      )
  }

  it {
    is_expected.to contain_apache__vhost('transmission.enormous.co.ck_ssl')
      .with(
        ensure: 'present',
        servername: 'transmission.enormous.co.ck',
        proxy_dest: 'http://localhost:9091',
        proxy_preserve_host: true,
        proxy_requests: false,
        docroot: '/var/www/html',
        port: 443,
        ssl: true,
      )
  }
end
