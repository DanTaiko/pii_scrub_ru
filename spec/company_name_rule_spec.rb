require "spec_helper"

RSpec.describe PiiScrubRu::CompanyNameRule do
  let(:first_names) { PiiScrubRu::NameDictionary.first_name_set(%w[Иван Мария Алексей Федор]) }

  def shown?(name, private_person: false)
    described_class.shown?(name: name, private_person: private_person, first_names: first_names)
  end

  {
    'ООО "Ромашка"' => true,
    "ООО «Иванов и партнеры»" => true,
    "OOO Romashka" => true,
    "АО НПО Энергия" => true,
    "Энергия АО" => true,
    "Ромашка" => false,
    "НПО Энергия" => false,
    "ИП Петров" => false,
    "И.П. Сидоров ООО" => false,
    "ООО ИПБОЮЛ Сидоров" => false,
    "КФХ Петрова ООО" => false,
    "ООО Индивидуальный предприниматель Петров" => false,
    "Петров Иван Сергеевич (ООО Альфа)" => false,
    "Ivan Petrov LLC" => false,
    "Petrov Ivan OOO" => false,
    "Alexey Petrov LLC" => false,
    "Fyodor Sidorov LLC" => false,
    "Петров И.И. ООО" => false,
    "Петров И. ООО" => false,
    "Петров ИИ ООО" => false,
    "ООО Ромашка info@romashka.ru" => false,
    "ООО Ромашка www.romashka.ru" => false,
    "ООО Ромашка 123456" => false,
    "" => false
  }.each do |name, expected|
    it "#{expected ? "shows" : "hides"} #{name.inspect}" do
      expect(shown?(name)).to be(expected)
    end
  end

  it "hides any name of a company flagged as a private person" do
    expect(shown?('ООО "Ромашка"', private_person: true)).to be(false)
  end

  it "drops the sole-trader marks from a name" do
    expect(described_class.without_marks("ИП Приватов Олег")).to eq("Приватов Олег")
  end

  it "drops the legal-form words from a name, so they never enter the dictionary" do
    expect(described_class.without_marks("ООО Квазимодов Евлампий")).to eq("Квазимодов Евлампий")
    expect(described_class.without_marks("Квазимодов Е.К. LLC")).to eq("Квазимодов Е.К.")
  end
end
