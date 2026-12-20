# pii_scrub_ru

Cuts personal data out of Russian business text before the text leaves your system, for
example before it is sent to a language model.

It removes:

- every case form of every name your application knows, in Cyrillic and in Latin spelling
  (case forms come from the [petrovich](https://rubygems.org/gems/petrovich) gem and from an
  ending table, in both genders);
- emails, URLs, Russian phone numbers and street addresses.

It also decides whether a counterparty name proves a legal entity (`ООО «Ромашка»`) and may be
shown, or may belong to a person (`ИП Петров`, `Petrov Ivan LLC`) and must be hidden.

The gem reads no database. You give it the names you know.

## Installation

```bash
bundle add pii_scrub_ru
```

Ruby 3.3 or later.

## Usage

```ruby
PiiScrubRu.configure do |config|
  config.hidden_mask = -> { "[hidden]" }
  config.first_name_source = -> { %w[Зиновий Анна] }
  config.name_source = lambda do |_first_names|
    [
      PiiScrubRu::NameEntry.surname("Маркеров"),
      PiiScrubRu::NameEntry.first("Зиновий"),
      PiiScrubRu::NameEntry.surname("Ли")
    ]
  end
end

PiiScrubRu.scrub("Позвонить Маркерову, тел. 8-916-123-45-67")
# => "Позвонить [hidden], тел. [hidden]"

PiiScrubRu::CompanyNameRule.shown?(name: "ООО «Ромашка»", private_person: false) # => true
PiiScrubRu::CompanyNameRule.shown?(name: "ИП Маркеров", private_person: false)   # => false
```

Both name sources must be set: until they are, a scrub raises `PiiScrubRu::NotConfigured`
rather than pass every name. Inside `name_source`, call `CompanyNameRule.shown?` with the
`first_names:` it receives; without it the rule would read the dictionary being built, and
raises `PiiScrubRu::RecursiveBuild`.

`config.common_words` lists ordinary words that never count as names (empty by default). A
case form of a known name that equals a listed word, in any letter case and in Latin spelling,
is not cut; the other forms of that name still are. A listed word that itself enters as a name
adds none of its case forms. A listed word or a legal form never enters the first-name set, so
it never hides a company. The cost: a real name equal to a listed word passes, so list only
words you have checked are not names your data holds.

`config.cut_names` (true by default) turns the name cut on. Set it to false to cut only
emails, URLs, phone numbers and addresses from a text: the scrub then builds and reads no name
dictionary. `CompanyNameRule` is not affected and still reads the dictionary's first names.

The dictionary is built once per process and rebuilt after `config.cache_ttl` seconds (600 by
default). A rebuild runs in one thread; the other threads keep the old dictionary meanwhile.
To pick up new names at once, call `PiiScrubRu::ProcessCache.reset!`. `PiiScrubRu.reset!`
also drops the configuration and is meant for tests.

## Limits

- A name the application does not hold passes.
- Ten unbroken digits are cut as a phone number, even when they are a tax number.
- A Latin word whose skeleton equals a known name is cut, even when it is an English word.
- An oblique form that drops a vowel of the base form passes when petrovich does not give it
  either: «Орла» of «Орел», «Любви» of «Любовь».
- A phone number with spaces around its dashes (`123 - 45 - 67`) passes. A foreign number
  passes (`+44 20 7946 0958`) or is cut only in part (`+375 29 123 45 67` keeps `+375 29`).
- A company name that holds a phone number written with spaces or dashes
  (`ООО Ромашка 8 916 123 45 67`, `ООО Ромашка тел 123-45-67`) can be shown: only five digits
  in a row mark a contact.
- A capitalized name after a street word is cut as an address, so «Дом Книги открыт» loses
  everything after «Дом».

## License

MIT. See `LICENSE`.
