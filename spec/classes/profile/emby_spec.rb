# frozen_string_literal: true

require 'spec_helper'

describe 'profile::emby' do
  include_context 'container account lookups'

  let(:pre_condition) { 'include profile::apache' }

  it { is_expected.to compile.with_all_deps }

  it { is_expected.to contain_group('emby').with(ensure: 'present', system: true) }
  it { is_expected.to contain_user('emby').with(ensure: 'present', system: true) }

  it { is_expected.to contain_file('/mnt/emby').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media/films').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/mnt/emby/media/series').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }
  it { is_expected.to contain_file('/var/lib/podman/volumes/configs/emby/config').with(ensure: 'directory', owner: 'emby', group: 'emby', mode: '0755') }

  it { is_expected.to contain_systemd__unit_file('emby.service').with(ensure: 'present', owner: 'emby', group: 'emby', mode: '0644', active: true, enable: true) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--env UID=1000}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--env GID=1000}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--env TZ=Europe/Brussels}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--volume=/var/lib/podman/volumes/configs/emby/config:/config:Z}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--volume=/mnt/emby/media/films:/media/films:Z}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--volume=/mnt/emby/media/series:/media/series:Z}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{--publish=8096:8096/tcp}) }
  it { is_expected.to contain_systemd__unit_file('emby.service').with(content: %r{docker.io/emby/embyserver_arm64v8}) }

  it { is_expected.to contain_firewalld_port('8096/tcp').with(ensure: 'present', zone: 'public', port: 8_096, protocol: 'tcp') }
end
