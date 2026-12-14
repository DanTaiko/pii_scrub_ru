module PiiScrubRu
  # The one comparison form of a word or a text: composed letters (a «й» typed as «и» and a
  # combining breve becomes one letter), no stress marks, no invisible format characters (soft hyphen, zero
  # width space), lower case, the small yo read as e, every dash (hyphen, en dash, em dash) as
  # a hyphen, each run of white space as one space, and inside a word that mixes Cyrillic and
  # Latin letters, the Latin look-alikes read as their Cyrillic twins. The letters are built
  # from code points so the source holds none of them.
  module Normalize
    SMALL_YO = 0x0451.chr(Encoding::UTF_8)
    SMALL_E = 0x0435.chr(Encoding::UTF_8)
    DASHES = [ 0x2013, 0x2014 ].map { |code| code.chr(Encoding::UTF_8) }.join
    FORMAT_CHARACTERS = /\p{Cf}/
    # After composition the short i and the yo are single letters, so a mark still left over
    # composes with nothing, such as a stress mark on a vowel, and is dropped.
    NON_COMPOSING_MARKS = /\p{Mn}/

    # Small letters only: the text is already in lower case when they are mapped, and each
    # capital look-alike (A B C E H K M O P T X Y) lowers to one of these.
    LATIN_LOOK_ALIKES = "acepxykmthbo"
    CYRILLIC_TWINS = [ 0x0430, 0x0441, 0x0435, 0x0440, 0x0445, 0x0443, 0x043A, 0x043C, 0x0442, 0x043D, 0x0432, 0x043E ]
                     .map { |code| code.chr(Encoding::UTF_8) }.join
    LETTER_RUN = /\p{L}+/

    module_function

    def call(text)
      plain = text.to_s.unicode_normalize(:nfc).gsub(NON_COMPOSING_MARKS, "").gsub(FORMAT_CHARACTERS, "").downcase
      plain.gsub(LETTER_RUN) { |word| cyrillic_look_alikes(word) }
           .tr(SMALL_YO, SMALL_E).tr(DASHES, "-").gsub(/\s+/, " ").strip
    end

    def cyrillic_look_alikes(word)
      return word unless word.match?(/\p{Cyrillic}/) && word.match?(/\p{Latin}/)

      word.tr(LATIN_LOOK_ALIKES, CYRILLIC_TWINS)
    end
  end
end
