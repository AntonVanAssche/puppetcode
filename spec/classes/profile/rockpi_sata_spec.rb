# frozen_string_literal: true

require 'spec_helper'

describe 'profile::rockpi_sata' do
  it { is_expected.to compile.with_all_deps }

  it {
    is_expected.to contain_exec('rockpi_sata_config_reload')
      .with(
        command: '/usr/bin/systemctl reload rockpi-sata.service',
        refreshonly: true,
        onlyif: '/usr/bin/systemctl is-active --quiet rockpi-sata.service'
      )
  }

  context 'with configuration options' do
    let(:params) do
      {
        'config' => {
          'fan' => {
            'lv0' => 35,
            'lv1' => 40,
            'lv2' => 50,
            'lv3' => 65,
          },
          'key' => {
            'click' => 'slider',
            'twice' => 'switch',
            'press' => 'none',
          },
          'time' => {
            'twice' => 0.7,
            'press' => 1.8,
          },
          'slider' => {
            'auto' => true,
            'time' => 10,
          },
          'oled' => {
            'rotate' => true,
            'f-temp' => false,
          },
          'mounts' => {
            'paths' => [
              '/',
              '/mnt/nas',
            ],
          },
        },
      }
    end

    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{lv0 = 35}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{lv1 = 40}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{lv2 = 50}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{lv3 = 65}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{click = slider}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{twice = switch}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{press = none}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{twice = 0.7}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{press = 1.8}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{auto = true}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{time = 10}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{rotate = true}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{f-temp = false}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').with(content: %r{paths = /, /mnt/nas}) }
    it { is_expected.to contain_file('/etc/rockpi-sata.conf').that_notifies('Exec[rockpi_sata_config_reload]') }
  end
end
