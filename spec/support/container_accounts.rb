# frozen_string_literal: true

require 'etc'

RSpec.shared_context 'container account lookups' do
  before do
    { 'emby' => 1000, 'pihole' => 1001, 'transmission' => 1002 }.each do |name, uid|
      allow(Etc).to receive(:getpwnam).with(name).and_return(double(uid: uid))
      allow(Etc).to receive(:getgrnam).with(name).and_return(double(gid: uid))
    end
  end
end
