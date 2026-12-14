require "set"
require "monitor"
require "petrovich"

require_relative "pii_scrub_ru/version"
require_relative "pii_scrub_ru/errors"
require_relative "pii_scrub_ru/configuration"
require_relative "pii_scrub_ru/process_cache"
require_relative "pii_scrub_ru/normalize"
require_relative "pii_scrub_ru/words"
require_relative "pii_scrub_ru/transliteration"
require_relative "pii_scrub_ru/case_forms"
require_relative "pii_scrub_ru/name_entry"
require_relative "pii_scrub_ru/name_dictionary"
require_relative "pii_scrub_ru/company_name_rule"
require_relative "pii_scrub_ru/text_scrubber"

# Cuts personal data out of Russian business text before the text leaves your system: emails,
# URLs, phone numbers, street addresses, and every case form of every name your own data holds.
# It also decides whether a counterparty's name proves a legal entity and may be shown.
module PiiScrubRu
  class << self
    def configuration = @configuration ||= Configuration.new

    def configure
      yield configuration
      ProcessCache.reset!
    end

    def scrub(text) = TextScrubber.scrub(text)

    # Drops the configuration as well as the cache, so the next scrub raises NotConfigured until
    # `configure` runs again. For tests. A host that only wants fresh names calls
    # `ProcessCache.reset!`.
    def reset!
      @configuration = nil
      ProcessCache.reset!
    end
  end
end
