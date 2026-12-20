# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_wittimr' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }

  it {
    is_expected.to contain_apache__vhost('enormous.co.ck_ssl')
      .with(
        ensure: 'present',
        servername: 'enormous.co.ck',
        proxy_dest: 'http://localhost:8080',
        proxy_preserve_host: true,
        proxy_requests: false,
        docroot: '/var/www/html',
        port: 443,
        ssl: true,
      )
  }
end
