module PiiScrubRu
  # Splits text into words: a run of letters ends at any non-letter (space, underscore, dot,
  # dash, digit), and a capital that follows a small letter starts a new word, so a file name
  # such as "PassportIvanov_1.pdf" still yields the surname as a word of its own.
  module Words
    WORD = /\p{Lu}+(?=\p{Lu}\p{Ll})|\p{Lu}?\p{Ll}+|\p{Lu}+/

    def self.split(text) = text.to_s.scan(WORD)
  end
end
