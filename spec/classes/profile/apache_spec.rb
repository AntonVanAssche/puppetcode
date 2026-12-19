# frozen_string_literal: true

require 'spec_helper'

describe 'profile::apache' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_class('apache') }
  it { is_expected.to contain_openssl__certificate__x509('enormous.co.ck').with(ensure: 'present', commonname: 'enormous.co.ck') }
  it { is_expected.to contain_logrotate__rule('apache2') }
end
