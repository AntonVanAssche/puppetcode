# frozen_string_literal: true

require 'yaml'

RSpec.configure do |config|
  debian_facts = FacterDB.get_facts('os.name=Debian and os.release.major=13').fetch(0)
  fixture_facts = YAML.safe_load_file(File.expand_path('../fixtures/default_facts.yaml', __dir__))

  config.default_facts = debian_facts.merge(fixture_facts.transform_keys(&:to_sym)) do |key, facts, overrides|
    (key == :networking) ? facts.merge(overrides) : overrides
  end
  config.default_trusted_facts = { 'certname' => 'puppetcode-spec' }
end
