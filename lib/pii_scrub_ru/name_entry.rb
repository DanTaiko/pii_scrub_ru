module PiiScrubRu
  # One name the host knows. `kind` is :surname, :first, :middle or :other (a word of a name
  # whose part is not known, such as a word of a company named after a person). A surname
  # counts from two letters, because two-letter surnames exist; every other kind from three.
  NameEntry = Data.define(:kind, :text) do
    def self.surname(text) = new(kind: :surname, text: text)
    def self.first(text) = new(kind: :first, text: text)
    def self.middle(text) = new(kind: :middle, text: text)
    def self.other(text) = new(kind: :other, text: text)

    def min_length = NameEntry::MIN_LENGTH.fetch(kind)
  end

  # Set apart from the block: a constant written inside a Data.define block lands in the outer
  # module, not in the class.
  NameEntry::MIN_LENGTH = { surname: 2, first: 3, middle: 3, other: 3 }.freeze
end
