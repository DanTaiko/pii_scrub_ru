module PiiScrubRu
  class Error < StandardError; end

  # The host has not given the gem its name sources, so a scrub would cut no name at all.
  class NotConfigured < Error; end

  # A name source asked for the dictionary it is building, for example by calling
  # CompanyNameRule.shown? without `first_names:`.
  class RecursiveBuild < Error; end
end
