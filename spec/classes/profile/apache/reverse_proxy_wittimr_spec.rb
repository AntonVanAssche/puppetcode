# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy_wittimr' do
  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apache__vhost('enormous.co.ck_ssl').with(
      proxy_dest: 'http://localhost:8080',
      port: 443,
      ssl: true,
    )
  end
end
