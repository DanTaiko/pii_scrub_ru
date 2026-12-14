module PiiScrubRu
  # Splits text into words: a run of letters ends at any non-letter (space, underscore, dot,
  # dash, digit), and a capital that follows a small letter starts a new word, so a file name
  # such as "PassportIvanov_1.pdf" still yields the surname as a word of its own. A combining
  # mark or an invisible format character (soft hyphen, zero width space) after a letter stays
  # inside the word, so a name with one hidden in it is still one word; Normalize removes it.
  module Words
    HIDDEN = /[\p{Mn}\p{Cf}]*/
    UPPER = /\p{Lu}#{HIDDEN}/
    LOWER = /\p{Ll}#{HIDDEN}/
    WORD = /#{UPPER}+(?=#{UPPER}\p{Ll})|#{UPPER}?#{LOWER}+|#{UPPER}+/

    def self.split(text) = text.to_s.scan(WORD)
  end
end
