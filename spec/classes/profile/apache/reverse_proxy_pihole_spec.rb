# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_pihole' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }

  it {
    is_expected.to contain_apache__vhost('pihole.enormous.co.ck_non-ssl')
      .with(
        servername: 'pihole.enormous.co.ck',
        port: 80,
        redirect_status: 'permanent',
        redirect_dest: 'https://pihole.enormous.co.ck/',
      )
  }

  it {
    is_expected.to contain_apache__vhost('pihole.enormous.co.ck_ssl')
      .with(
        ensure: 'present',
        servername: 'pihole.enormous.co.ck',
        proxy_dest: 'http://marge.enormous.co.ck:80',
        proxy_preserve_host: true,
        proxy_requests: false,
        docroot: '/var/www/html',
        port: 443,
        ssl: true,
        rewrites: [
          {
            'rewrite_rule' => ['^/$ /admin [R]'],
          },
        ],
      )
  }
end
