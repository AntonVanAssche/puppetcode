# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_emby' do
  include_context 'container account lookups'

  let(:pre_condition) { "include profile::apache\ninclude profile::emby" }

  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apache__vhost('emby.enormous.co.ck_non-ssl').with(
      servername: 'emby.enormous.co.ck',
      port: 80,
      redirect_status: 'permanent',
      redirect_dest: 'https://emby.enormous.co.ck/',
    )
  end

  it do
    is_expected.to contain_apache__vhost('emby.enormous.co.ck_ssl').with(
      proxy_dest: 'http://localhost:8096',
      port: 443,
      ssl: true,
    )
  end
end
