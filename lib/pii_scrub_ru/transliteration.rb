module PiiScrubRu
  # Latin spellings of names. A name can be written in Latin letters in many ways (yuliya,
  # iuliia, julia), so both sides are reduced to one skeleton: the dictionary stores the
  # skeleton of every Cyrillic form, and a Latin word in a text is cut when its skeleton is
  # there. The skeleton merges the common spelling variants and nothing else.
  module Transliteration
    LATIN = {
      "а" => "a", "б" => "b", "в" => "v", "г" => "g", "д" => "d", "е" => "e", "ж" => "zh",
      "з" => "z", "и" => "i", "й" => "y", "к" => "k", "л" => "l", "м" => "m", "н" => "n",
      "о" => "o", "п" => "p", "р" => "r", "с" => "s", "т" => "t", "у" => "u", "ф" => "f",
      "х" => "kh", "ц" => "ts", "ч" => "ch", "ш" => "sh", "щ" => "shch", "ъ" => "", "ы" => "y",
      "ь" => "", "э" => "e", "ю" => "yu", "я" => "ya"
    }.freeze

    # Consonant clusters first (x read as ks), then y and j read as i, then "io" read as e
    # (the yo is written e on the Cyrillic side), then an i before e or o dropped, then
    # doubled letters as one. So yuliya, iuliia, julia and yulia all become "iulia"; alexey
    # and aleksei become "aleksei"; alekseyev and alexeev become "aleksev"; pyotr and fiodor
    # become "petr" and "fedor", as the Cyrillic forms do.
    SKELETON = [
      [ /shch|sch/, "s" ], [ /kh/, "h" ], [ /x/, "ks" ], [ /ts|tz/, "c" ], [ /zh/, "z" ],
      [ /ch/, "c" ], [ /sh/, "s" ], [ /[yj]/, "i" ], [ /io/, "e" ], [ /i(?=[eo])/, "" ],
      [ /w/, "v" ], [ /(.)\1+/, '\1' ]
    ].freeze

    module_function

    # A normalized Cyrillic word in Latin letters; a letter outside the table is kept.
    def latin(word) = word.each_char.map { |char| LATIN.fetch(char, char) }.join

    def skeleton(latin_word)
      SKELETON.reduce(latin_word.downcase) { |text, (pattern, replacement)| text.gsub(pattern, replacement) }
    end

    def latin?(word) = word.match?(/\A[a-z]+\z/i)
  end
end
