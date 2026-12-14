module PiiScrubRu
  # The one comparison form of a word or a text: lower case, the small yo read as e, every
  # dash (hyphen, en dash, em dash) as a hyphen, and each run of white space as one space. The
  # letters are built from code points so the source holds none of them.
  module Normalize
    SMALL_YO = 0x0451.chr(Encoding::UTF_8)
    SMALL_E = 0x0435.chr(Encoding::UTF_8)
    DASHES = [ 0x2013, 0x2014 ].map { |code| code.chr(Encoding::UTF_8) }.join

    def self.call(text)
      text.to_s.downcase.tr(SMALL_YO, SMALL_E).tr(DASHES, "-").gsub(/\s+/, " ").strip
    end
  end
end
