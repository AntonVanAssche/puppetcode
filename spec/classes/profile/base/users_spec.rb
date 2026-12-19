# frozen_string_literal: true

require 'spec_helper'

describe 'profile::base::users' do
  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_group('homer').with_gid(1000) }

  it do
    is_expected.to contain_user('homer').with(
      uid: 1000,
      gid: 1000,
      managehome: true,
      home: '/home/homer',
    )
  end

  it do
    is_expected.to contain_file_line('homer_set_vi').with(
      path: '/home/homer/.bashrc',
      match: '^set -o (vi|emacs)$',
      line: 'set -o vi',
    )
  end
end
