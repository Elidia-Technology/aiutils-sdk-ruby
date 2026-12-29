# frozen_string_literal: true

require_relative "lib/aiutils/version"

Gem::Specification.new do |spec|
  spec.name = "aiutils"
  spec.version = AiUtils::VERSION
  spec.authors = ["AiUtils.io"]
  spec.email = ["support@aiutils.io"]

  spec.summary = "Ruby client for the AiUtils Developer API"
  spec.description = "Official Ruby SDK for the AiUtils Developer API — a unified gateway to chat, " \
                      "image, embedding, and media generation models from many AI providers, plus " \
                      "wallet, billing, webhooks, files, tools, batch, teams, usage, and referrals."
  spec.homepage = "https://developer.aiutils.io"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/Elidia-Technology/aiutils-sdk-ruby"

  spec.files = Dir.chdir(__dir__) do
    Dir.glob("lib/**/*.rb") + %w[README.md aiutils.gemspec Gemfile]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "faraday", ">= 2.0", "< 3.0"
  spec.add_dependency "faraday-multipart", ">= 1.0", "< 2.0"

  spec.add_development_dependency "rspec", "~> 3.13"
  spec.add_development_dependency "webmock", "~> 3.23"
  spec.add_development_dependency "rake", "~> 13.0"
end
