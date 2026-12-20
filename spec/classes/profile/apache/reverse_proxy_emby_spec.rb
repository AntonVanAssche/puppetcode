# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_emby' do
  include_context 'container account lookups'

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }
  it { is_expected.to contain_class('profile::emby') }

  it {
    is_expected.to contain_apache__vhost('emby.enormous.co.ck_non-ssl')
      .with(
        servername: 'emby.enormous.co.ck',
        port: 80,
        redirect_status: 'permanent',
        redirect_dest: 'https://emby.enormous.co.ck/',
      )
  }

  it {
    is_expected.to contain_apache__vhost('emby.enormous.co.ck_ssl')
      .with(
        ensure: 'present',
        servername: 'emby.enormous.co.ck',
        proxy_dest: 'http://localhost:8096',
        proxy_preserve_host: true,
        proxy_requests: false,
        docroot: '/var/www/html',
        port: 443,
        ssl: true,
      )
  }
end
