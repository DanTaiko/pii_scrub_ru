module PiiScrubRu
  # Whether a counterparty's name may be shown: only when it proves a legal entity and carries
  # nothing that points at a person. Everything unclear is hidden, because a "private person"
  # flag alone misses many sole traders.
  module CompanyNameRule
    CONTACT_MARKS = %r{@|https?://|www\.|\d{5,}}i
    QUOTED = /«[^»]*»|"[^"]*"/
    # An initial next to a capitalized word: «И.» or «И.И.», or two capitals without dots
    # («Петров ИИ», «ИИ Петров»). The capitals pair is checked against the legal forms, so
    # «Энергия АО» stays a legal name.
    DOTTED_INITIAL = /(?<!\p{L})\p{Lu}\.(?:\s?\p{Lu}\.)?/
    CAPITAL_PAIR_AFTER = /\p{Lu}\p{Ll}+\s+(\p{Lu}{2})(?!\p{L})/
    CAPITAL_PAIR_BEFORE = /(?<!\p{L})(\p{Lu}{2})\s+\p{Lu}\p{Ll}+/

    module_function

    def shown?(name:, private_person:, first_names: NameDictionary.current.first_names)
      return false if private_person || name.to_s.strip.empty?
      return false unless normalized_words(name).any? { |word| legal_forms.include?(word) }
      return false if sole_trader?(name) || name.match?(CONTACT_MARKS)

      outside_quotes = name.gsub(QUOTED, " ")
      return false if initials?(outside_quotes)

      normalized_words(outside_quotes).none? { |word| first_name?(word, first_names) }
    end

    def sole_trader?(name)
      text = Normalize.call(name)
      normalized_words(name).any? { |word| sole_trader_words.include?(word) } ||
        PiiScrubRu.configuration.sole_trader_phrases.any? { |phrase| text.include?(phrase) }
    end

    # The name without its sole-trader and legal-form words, for a host that adds a hidden
    # company's name words to the name dictionary: a legal form left in would cut that form out
    # of every text. The name is split at spaces, not into words, so an initial keeps its dot
    # and the rest still has the shape of a full name.
    def without_marks(name)
      name.to_s.split.reject { |token| mark_token?(token) }.join(" ")
    end

    def mark_token?(token)
      words = Words.split(token).map { |word| Normalize.call(word) }
      words.any? && words.all? { |word| sole_trader_words.include?(word) || legal_forms.include?(word) }
    end

    def initials?(text)
      return true if text.match?(DOTTED_INITIAL)

      pairs = text.scan(CAPITAL_PAIR_AFTER).flatten + text.scan(CAPITAL_PAIR_BEFORE).flatten
      pairs.any? { |pair| !legal_forms.include?(Normalize.call(pair)) }
    end

    def first_name?(word, first_names)
      return first_names.include?(Transliteration.skeleton(word)) if Transliteration.latin?(word)

      first_names.include?(word)
    end

    def normalized_words(text) = Words.split(text).map { |word| Normalize.call(word) }
    def legal_forms = PiiScrubRu.configuration.legal_forms
    def sole_trader_words = PiiScrubRu.configuration.sole_trader_words
  end
end
