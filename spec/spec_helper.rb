# frozen_string_literal: true

require 'voxpupuli/test/spec_helper'
require_relative 'support/facts'
require_relative 'support/container_accounts'

RSpec.configure do |config|
  config.module_path = [
    File.expand_path('../modules', __dir__),
    File.expand_path('../site-modules', __dir__),
  ].join(File::PATH_SEPARATOR)
  config.hiera_config = File.expand_path('fixtures/hiera.yaml', __dir__)
end
