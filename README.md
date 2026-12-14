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

The dictionary is built once per process and rebuilt after `config.cache_ttl` seconds (600 by
default). A rebuild runs in one thread; the other threads keep the old dictionary meanwhile.

## Limits

- A name the application does not hold passes.
- Ten unbroken digits are cut as a phone number, even when they are a tax number.
- A Latin word whose skeleton equals a known name is cut, even when it is an English word.

## License

MIT. See `LICENSE`.
