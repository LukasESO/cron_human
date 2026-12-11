# frozen_string_literal: true

require_relative 'lib/cron_human/version'

Gem::Specification.new do |spec|
  spec.name = 'cron_human'
  spec.version = CronHuman::VERSION
  spec.authors = ['LukasESO']
  spec.summary = 'Parse, describe, compile, and schedule standard Cron expressions'
  spec.description = 'A dependency-free Cron parser, natural-language describer, and calendar scheduler.'
  spec.homepage = 'https://github.com/LukasESO/cron_human'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.1.0'
  spec.files = `git ls-files -z 2>/dev/null`.split("\x0").grep_v(%r{\A(?:test|spec|features)/})
  spec.bindir = 'exe'
  spec.executables = ['cron-human']
  spec.require_paths = ['lib']
  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'rubygems_mfa_required' => 'true'
  }
end
