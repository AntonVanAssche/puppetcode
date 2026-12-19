# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('profile::apache') }
  it { is_expected.to contain_class('apache::mod::rewrite') }

  it {
    is_expected.to contain_apache__vhost('enormous.co.ck-non-ssl')
      .with(
        servername: 'enormous.co.ck',
        port: 80,
        docroot: '/var/www/html/',
        redirect_status: 'permanent',
        redirect_dest: 'https://enormous.co.ck/',
      )
  }
end
