require_relative "lib/pii_scrub_ru/version"

Gem::Specification.new do |spec|
  spec.name = "pii_scrub_ru"
  spec.version = PiiScrubRu::VERSION
  spec.authors = [ "Konstantin Nechepurenko" ]
  spec.summary = "Cuts Russian personal names, phones, emails and addresses out of business text."
  spec.description = "Removes every case form of the names your application knows (with petrovich), " \
                     "their Latin spellings, emails, URLs, phone numbers and street addresses from free " \
                     "text, and decides whether a counterparty name proves a legal entity."
  spec.license = "MIT"
  spec.homepage = "https://github.com/DanTaiko/pii_scrub_ru"
  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }
  spec.required_ruby_version = ">= 3.3"
  # Read from the gem folder, so the list is the same whatever folder loads this gemspec.
  spec.files = Dir.chdir(__dir__) { Dir["lib/**/*.rb", "CHANGELOG.md", "LICENSE", "README.md"] }
  spec.require_paths = [ "lib" ]

  spec.add_dependency "petrovich", "~> 1.2"
end
