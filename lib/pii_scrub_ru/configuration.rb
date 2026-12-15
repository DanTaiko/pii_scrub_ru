module PiiScrubRu
  # What the host application supplies. The gem reads no database: the host hands it the names
  # it knows, as two callables the dictionary calls on every rebuild.
  class Configuration
    DEFAULT_LEGAL_FORMS = %w[
      ооо ooo ао оао зао пао нао тоо фгуп гуп муп фку фкп фгбу фгбоу гбпоу гбу гку гау мбу мку мау
      ано нко нп llc llp ltd gmbh inc jsc corp
    ].freeze
    DEFAULT_SOLE_TRADER_WORDS = %w[ип ипбоюл чп кфх самозанятый физлицо].freeze
    DEFAULT_SOLE_TRADER_PHRASES = [ "и.п.", "индивидуальный предприниматель", "физ. лицо", "физическое лицо" ].freeze

    # first_name_source: -> { Enumerable of String }, every first name the host knows.
    # name_source: ->(first_names) { Enumerable of NameEntry }; it receives the first-name set
    #   (with Latin spellings) so it can ask CompanyNameRule which company names are hidden.
    # hidden_mask: -> { String }, the text that replaces a cut part.
    # cache_ttl: seconds before the dictionary is rebuilt.
    # common_words: Enumerable of String, ordinary words that never count as names.
    # cut_names: true cuts every known name from a text; false cuts only the patterns (emails,
    #   URLs, phones, addresses) and builds no dictionary for a text. CompanyNameRule still
    #   reads the dictionary either way.
    attr_accessor :first_name_source, :name_source, :hidden_mask, :cache_ttl,
                  :legal_forms, :sole_trader_words, :sole_trader_phrases, :common_words,
                  :cut_names

    # The default sources raise, because a gem that silently knows no names would pass every
    # name through.
    def initialize
      @first_name_source = -> { raise NotConfigured, "set PiiScrubRu.configuration.first_name_source" }
      @name_source = ->(_first_names) { raise NotConfigured, "set PiiScrubRu.configuration.name_source" }
      @hidden_mask = -> { "[hidden]" }
      @cache_ttl = 600
      @common_words = []
      @cut_names = true
      @legal_forms = DEFAULT_LEGAL_FORMS
      @sole_trader_words = DEFAULT_SOLE_TRADER_WORDS
      @sole_trader_phrases = DEFAULT_SOLE_TRADER_PHRASES
    end

    def mask = hidden_mask.call
  end
end
