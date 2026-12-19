# Match the OpenVox major version used by the deployed agents.
source 'https://rubygems.org'

gem 'openvox', ENV.fetch('OPENVOX_GEM_VERSION', '~> 9.0'), require: false
# FacterDB's jgrep dependency uses JSON.create_id=, which is unavailable in json 3.x.
gem 'json', '< 3.0'
gem 'r10k', require: false
gem 'voxpupuli-test', require: false
