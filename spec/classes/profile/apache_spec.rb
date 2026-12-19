# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_openssl__certificate__x509('enormous.co.ck').with(ensure: 'present', commonname: 'enormous.co.ck') }

  it {
    is_expected.to contain_class('apache')
      .with(
        default_vhost: false,
        default_ssl_cert: '/etc/ssl/certs/enormous.co.ck.crt',
        default_ssl_key: '/etc/ssl/certs/enormous.co.ck.key',
        default_ssl_reload_on_change: true,
        service_restart: '/usr/bin/systemctl reload apache2.service',
        log_formats: {
          'default' => '%{X-Forwarded-For}i %l %u [%{%d/%b/%Y %T}t.%{msec_frac}t %{%z}t] \"%r\" %s %b %D \"%{Referer}i\" \"%{User-agent}i\"',
        },
      )
  }
  it { is_expected.to contain_class('apache').that_requires('Openssl::Certificate::X509[enormous.co.ck]') }

  it {
    is_expected.to contain_logrotate__rule('apache2')
      .with(
        ensure: 'present',
        path: '/var/log/apache2/*.log',
        rotate: 30,
        rotate_every: 'day',
        delaycompress: false,
        ifempty: false,
        missingok: true,
        sharedscripts: true,
        postrotate: '/etc/init.d/apache2 reload > /dev/null',
      )
  }
end
