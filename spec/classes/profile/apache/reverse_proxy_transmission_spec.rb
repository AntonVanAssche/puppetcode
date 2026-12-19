# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_transmission' do
  include_context 'container account lookups'

  let(:pre_condition) { "include profile::apache\ninclude profile::transmission" }

  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apache__vhost('transmission.enormous.co.ck_non-ssl').with(
      servername: 'transmission.enormous.co.ck',
      port: 80,
      redirect_status: 'permanent',
      redirect_dest: 'https://transmission.enormous.co.ck/',
    )
  end

  it do
    is_expected.to contain_apache__vhost('transmission.enormous.co.ck_ssl').with(
      proxy_dest: 'http://localhost:9091',
      port: 443,
      ssl: true,
    )
  end
end
