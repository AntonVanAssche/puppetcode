# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_grafana' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apache__vhost('grafana.enormous.co.ck_non-ssl').with(
      servername: 'grafana.enormous.co.ck',
      port: 80,
      redirect_status: 'permanent',
      redirect_dest: 'https://grafana.enormous.co.ck/',
    )
  end

  it do
    is_expected.to contain_apache__vhost('grafana.enormous.co.ck_ssl').with(
      proxy_dest: 'http://localhost:3000',
      port: 443,
      ssl: true,
    )
  end
end
