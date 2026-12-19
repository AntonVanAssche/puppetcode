# frozen_string_literal: true

require 'spec_helper'

describe 'profile::emby' do
  include_context 'container account lookups'

  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_group('emby').with(ensure: 'present', system: true) }
  it { is_expected.to contain_user('emby').with(system: true) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(active: true, enable: true) }
  it { is_expected.to contain_firewalld_port('8096/tcp').with(port: 8096, protocol: 'tcp') }

  it { is_expected.to contain_file('/mnt/emby').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media/films').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media/series').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/emby/config').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
end
