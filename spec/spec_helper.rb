require "pii_scrub_ru"

# Invented people only. Each example starts from this configuration and an empty cache.
module PiiScrubRuSpecWorld
  PEOPLE = [
    %w[Маркеров Зиновий Петрович],
    %w[Достоевский Анна Петровна],
    %w[Достоевская Мария Ивановна],
    %w[Гоголь Николай Васильевич],
    %w[Ким Яна Сергеевна],
    %w[Ли Олег Ильич],
    %w[Королев Олег Ильич],
    %w[Абрамович Савва Ильич],
    %w[Алексеев Алексей Федорович],
    %w[Достоевский Федор Михайлович],
    %w[Орел Петр Федорович]
  ].freeze

  def self.configure!
    PiiScrubRu.reset!
    PiiScrubRu.configure do |config|
      config.hidden_mask = -> { "[скрыто]" }
      config.first_name_source = -> { PEOPLE.map { |person| person[1] } + %w[Савва] }
      config.name_source = lambda do |first_names|
        people = PEOPLE.flat_map do |last, first, middle|
          [ PiiScrubRu::NameEntry.surname(last), PiiScrubRu::NameEntry.first(first), PiiScrubRu::NameEntry.middle(middle) ]
        end
        contact = [ PiiScrubRu::NameEntry.surname("Контактов") ]
        company = [ "ИП Приватов Олег", "ПЕТРУНИН СЕМЕН" ].flat_map do |name|
          next [] if PiiScrubRu::CompanyNameRule.shown?(name: name, private_person: false, first_names: first_names)

          [ PiiScrubRu::NameEntry.other(PiiScrubRu::CompanyNameRule.without_marks(name)) ]
        end
        people + contact + company
      end
    end
  end
end

RSpec.configure do |config|
  config.before { PiiScrubRuSpecWorld.configure! }
  config.disable_monkey_patching!
  config.order = :random
end
