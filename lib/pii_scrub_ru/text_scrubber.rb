module PiiScrubRu
  # Cuts what points at a person from a text: emails, URLs, phone numbers, street addresses and,
  # while `cut_names` is on, every known name. A name the host does not hold passes; so does a
  # phone number written in a grouping the patterns do not know.
  module TextScrubber
    EMAIL = /[\p{L}\p{N}._%+\-]+@[\p{L}\p{N}.\-]+\.\p{L}{2,}/
    URL = %r{(?:https?://|www\.)\S+}i

    # Ten digits grouped 3-3-2-2 or 3-3-4 or unbroken, the first group optionally bracketed,
    # optionally after +7, 7 or 8; and the local 3-2-2 form. Any other grouping is not a phone,
    # so a date range (2-2-4) and an invoice number (5-5) stay. Ten unbroken digits are cut even
    # when they are a tax number: the pattern cannot tell them apart.
    PHONE = /(?<!\d)(?:\+?[78][ .\-]?)?(?:\(\d{3}\)|\d{3})[ .\-]?\d{3}(?:[ .\-]?\d{2}[ .\-]?\d{2}|[ .\-]?\d{4})(?!\d)/
    LOCAL_PHONE = /(?<!\d)\d{3}[ .\-]\d{2}[ .\-]\d{2}(?!\d)/

    # A street or building word and the rest of that part of the address, up to the next comma,
    # semicolon or line end. A full word or an abbreviation (with a dot or without) must be
    # followed by a capital or a digit, and must not follow a letter or a dot, so «т.д.»,
    # «прием» and «площадь склада» stay. «Дом Книги» is still cut: the rule cannot tell a
    # name of a place from a street.
    STREET_WORDS = %w[улица проспект переулок шоссе набережная бульвар площадь микрорайон дом квартира корпус строение].freeze
    STREET_ABBREVIATIONS = %w[пр-т б-р ул пр пер наб пл мкр кв корп стр д ш].freeze
    TAIL = /[^,;\n]*/
    ADDRESS = Regexp.union(
      /(?<![\p{L}.])(?i:#{STREET_WORDS.join("|")})\s(?=[\p{Lu}\d])#{TAIL}/,
      /(?<![\p{L}.])(?i:#{STREET_ABBREVIATIONS.map { |word| Regexp.escape(word) }.join("|")})(?:\.\s?|\s)(?=[\p{Lu}\d])#{TAIL}/
    )

    PATTERNS = [ EMAIL, URL, PHONE, LOCAL_PHONE, ADDRESS ].freeze

    module_function

    def scrub(text)
      return text if text.nil? || text.to_s.empty?

      mask = PiiScrubRu.configuration.mask
      cut = PATTERNS.reduce(text.to_s) { |result, pattern| result.gsub(pattern, mask) }
      return cut unless PiiScrubRu.configuration.cut_names

      dictionary = NameDictionary.current
      cut.gsub(Words::WORD) { |word| dictionary.name_word?(word) ? mask : word }
    end
  end
end
