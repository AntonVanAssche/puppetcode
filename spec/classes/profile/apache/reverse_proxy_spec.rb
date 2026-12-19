# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache::reverse_proxy' do
  it { is_expected.to compile.with_all_deps }

  it do
    is_expected.to contain_apache__vhost('enormous.co.ck-non-ssl').with(
      redirect_status: 'permanent',
      redirect_dest: 'https://enormous.co.ck/',
    )
  end
end
