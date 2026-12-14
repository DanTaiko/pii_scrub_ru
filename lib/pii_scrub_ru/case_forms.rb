module PiiScrubRu
  # Every case form of a normalized name word: the union of what the petrovich gem gives in
  # both genders (the gender of a contact is rarely known) and what this module's own ending
  # table gives. A form either source knows is cut, because a missed form is a leak and an extra
  # form costs at most one ordinary word.
  module CaseForms
    # Ending => the forms that replace it, longest endings first; the empty ending is the
    # consonant fallback and stays last. Singular cases, then the plural forms a family name
    # takes («Петровых», «Достоевских»).
    ENDINGS = [
      [ "ий", %w[ий ия ию ием ии ого ому им ом их] ],
      [ "ый", %w[ый ого ому ым ом ых] ],
      [ "ой", %w[ой ого ому ым ом ых их] ],
      [ "ей", %w[ей ея ею еем ее] ],
      [ "ай", %w[ай ая аю аем ае] ],
      [ "ая", %w[ая ой ую их ых] ],
      [ "яя", %w[яя ей юю] ],
      [ "ия", %w[ия ии ию ией] ],
      [ "ья", %w[ья ьи ье ью ьей] ],
      [ "а", %w[а ы и е у ой ою] ],
      [ "я", %w[я и е ю ей ею] ],
      [ "ь", %w[ь я ю ем е и ью] ],
      [ "", [ "" ] + %w[а у ом ем ым е ой ы ою ых их] ]
    ].freeze

    PETROVICH_CASES = %i[genitive dative accusative instrumental prepositional].freeze
    PETROVICH_KEYS = { surname: :lastname, first: :firstname, middle: :middlename, other: :lastname }.freeze

    module_function

    def of(word, kind)
      (table_forms(word) + petrovich_forms(word, kind)).uniq
    end

    def table_forms(word)
      ending, forms = ENDINGS.find { |suffix, _| word.end_with?(suffix) && word.length > suffix.length }
      base = word.delete_suffix(ending)
      forms.map { |form| base + form }
    end

    # petrovich reads the nominative; a word it cannot decline yields no forms from it, and the
    # table's forms still stand.
    def petrovich_forms(word, kind)
      key = PETROVICH_KEYS.fetch(kind)
      %i[male female].flat_map do |gender|
        PETROVICH_CASES.map { |grammatical_case| Normalize.call(Petrovich(key => word, gender: gender).to(grammatical_case).public_send(key)) }
      end
    rescue StandardError
      []
    end
  end
end
