module PiiScrubRu
  # Every case form of every name the host knows, in Cyrillic and as Latin skeletons, and the
  # set of first names. A name is matched by its exact forms, never by a prefix: a prefix cuts
  # ordinary words that begin with a name. The known gaps are a form neither decliner gives and
  # a name the host does not hold.
  class NameDictionary
    # A full name: two or three words, each capitalized, all capitals or an initial, in any
    # order, so «ИВАНОВ ИВАН» and «Иванов И.И.» match. A word in small letters breaks the shape,
    # so a role such as «Отдел продаж» does not turn two ordinary words into names.
    NAME_WORD = /(?:\p{Lu}\p{Ll}+(?:-\p{Lu}\p{Ll}+)?|\p{Lu}{2,}|\p{Lu}\.)/
    FIO_SHAPE = /\A\s*#{NAME_WORD}(?:\s*#{NAME_WORD}){1,2}\s*\z/

    LATIN_MIN_LENGTH = 3

    BUILDING = :pii_scrub_ru_building_name_dictionary

    # A name source that reads the dictionary it is building would recurse until the stack runs
    # out, so this thread's build is marked and such a read raises at once.
    def self.current
      if Thread.current[BUILDING]
        raise RecursiveBuild, "a name source read the name dictionary; pass first_names: to CompanyNameRule.shown?"
      end

      ProcessCache.fetch(:pii_scrub_ru_name_dictionary) { build }
    end

    def self.build
      Thread.current[BUILDING] = true
      first_names = first_name_set(PiiScrubRu.configuration.first_name_source.call)
      new(entries: PiiScrubRu.configuration.name_source.call(first_names), first_names: first_names,
          common_words: PiiScrubRu.configuration.common_words)
    ensure
      Thread.current[BUILDING] = nil
    end

    # The normalized first names of three letters or more, with the Latin skeleton of each, so
    # a company rule can find «Ivan» as well as «Иван». A legal form or a common word is never a
    # first name: a first-name field that holds «ООО Ромашка» would otherwise make «ООО» a first
    # name, and the company rule would hide every company named with it.
    def self.first_name_set(names)
      config = PiiScrubRu.configuration
      never = (config.legal_forms.to_a + config.common_words.to_a).map { |word| Normalize.call(word) }.to_set
      words = names.flat_map { |name| Words.split(name) }.map { |word| Normalize.call(word) }
                   .select { |word| word.length >= NameEntry::MIN_LENGTH.fetch(:first) && !never.include?(word) }
      (words + words.map { |word| Transliteration.skeleton(Transliteration.latin(word)) }).to_set.freeze
    end

    def self.full_name_shape?(text) = text.to_s.match?(FIO_SHAPE)

    attr_reader :first_names

    # common_words: ordinary words that are never names, even when a name's case form equals
    # one of them; the cost is that a real name equal to a listed word is not cut. A listed word
    # adds none of its case forms either, so «продукт» does not cut «продукты».
    def initialize(entries:, first_names:, common_words: [])
      @common_forms = common_words.map { |word| Normalize.call(word) }.reject(&:empty?).to_set.freeze
      @common_skeletons = @common_forms.map { |form| skeleton_of(form) }.to_set.freeze
      @forms = Set.new
      @skeletons = Set.new
      entries.each { |entry| add(entry) }
      @forms.freeze
      @skeletons.freeze
      @first_names = first_names
    end

    def name_word?(word)
      normalized = Normalize.call(word)
      if Transliteration.latin?(normalized)
        skeleton = Transliteration.skeleton(normalized)
        return @skeletons.include?(skeleton) && !@common_skeletons.include?(skeleton)
      end

      @forms.include?(normalized) && !@common_forms.include?(normalized)
    end

    def size = @forms.size

    private

    def add(entry)
      Words.split(entry.text).each do |word|
        normalized = Normalize.call(word)
        next if normalized.length < entry.min_length || @common_forms.include?(normalized)

        CaseForms.of(normalized, entry.kind).each do |form|
          next if @common_forms.include?(form)

          @forms << form
          # A Latin skeleton of two letters («an», «li») is an English word too often.
          @skeletons << skeleton_of(form) if form.length >= LATIN_MIN_LENGTH
        end
      end
    end

    # A listed word may itself be written in Latin letters; it is not spelled again.
    def skeleton_of(form)
      Transliteration.skeleton(Transliteration.latin?(form) ? form : Transliteration.latin(form))
    end
  end
end
