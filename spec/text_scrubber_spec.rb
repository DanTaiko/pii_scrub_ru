require "spec_helper"

RSpec.describe PiiScrubRu::TextScrubber do
  {
    "Позвонить Маркерову завтра" => "Позвонить %<h>s завтра",
    "для Достоевского" => "для %<h>s",
    "у Достоевской" => "у %<h>s",
    "о Достоевских" => "о %<h>s",
    "письмо Гоголю" => "письмо %<h>s",
    "с Гоголем" => "с %<h>s",
    "с Абрамовичем" => "с %<h>s",
    "у Маркеровых" => "у %<h>s",
    "Анне Петровне" => "%<h>s %<h>s",
    "Ким и Яна" => "%<h>s и %<h>s",
    "есть Ли вопрос" => "есть %<h>s вопрос",
    "Помощник Контактова" => "Помощник %<h>s",
    "оплата Приватову" => "оплата %<h>s",
    "счет Петрунину" => "счет %<h>s",
    "Паспорт_Маркеров.pdf" => "Паспорт_%<h>s.pdf",
    "pasport_markerov.pdf" => "pasport_%<h>s.pdf",
    "letter to Markerovu" => "letter to %<h>s",
    "for Julia and Yuliya" => "for Julia and Yuliya",
    "from Alexey and Alexei" => "from %<h>s and %<h>s",
    "Alexeev, Alekseyev" => "%<h>s, %<h>s",
    "Dostoyevsky" => "%<h>s",
    "Fyodor, Fiodor, Pyotr, Oryol" => "%<h>s, %<h>s, %<h>s, %<h>s",
    "send the report to Peter" => "send the report to Peter",
    "ДостоевскийАН" => "%<h>sАН",
    "звонить +7 (916) 123-45-67 или 8-916-123-45-67" => "звонить %<h>s или %<h>s",
    "местный 123-45-67" => "местный %<h>s",
    "почта ivan@example.ru" => "почта %<h>s",
    "сайт https://example.ru/x и www.example.ru" => "сайт %<h>s и %<h>s",
    "адрес: ул. Ленина 5, кв. 7; срочно" => "адрес: %<h>s, %<h>s; срочно",
    "адрес: ул Ленина 5, кв 7; срочно" => "адрес: %<h>s, %<h>s; срочно",
    "д 5, корп 2" => "%<h>s, %<h>s",
    "за период 01.11.2026 - 30.11.2026" => "за период 01.11.2026 - 30.11.2026",
    "счет 12345-67890" => "счет 12345-67890",
    "и т.д. по плану" => "и т.д. по плану",
    "прием в среду" => "прием в среду",
    "Склад принял" => "Склад принял",
    "лизинг и аренда" => "лизинг и аренда",
    "улица Ленина 5" => "%<h>s",
    "площадь склада выросла" => "площадь склада выросла",
    "дом моды закрыт" => "дом моды закрыт",
    "Дом Книги открыт" => "%<h>s"
  }.each do |text, expected|
    it "turns #{text.inspect} into #{expected.inspect}" do
      expect(described_class.scrub(text)).to eq(format(expected, h: "[скрыто]"))
    end
  end

  describe "a configured common word" do
    before do
      PiiScrubRu.configuration.common_words = %w[ГОГОЛЕМ]
      PiiScrubRu::ProcessCache.reset!
    end

    it "keeps the listed form of a name and cuts its other forms" do
      expect(described_class.scrub("с Гоголем и Гоголю")).to eq("с Гоголем и [скрыто]")
    end

    it "keeps the Latin spelling of the listed form and cuts the other Latin forms" do
      expect(described_class.scrub("Gogolem and Gogolyu")).to eq("Gogolem and [скрыто]")
    end
  end

  describe "with cut_names off" do
    before { PiiScrubRu.configuration.cut_names = false }

    it "keeps every name and still cuts the patterns" do
      text = "Позвонить Маркерову, тел. 8-916-123-45-67, почта ivan@example.ru, ул. Ленина 5"

      expect(described_class.scrub(text)).to eq("Позвонить Маркерову, тел. [скрыто], почта [скрыто], [скрыто]")
    end

    it "builds no name dictionary" do
      PiiScrubRu.configuration.name_source = ->(_first_names) { raise "the dictionary was built" }
      PiiScrubRu::ProcessCache.reset!

      expect(described_class.scrub("для Достоевского и Гоголю")).to eq("для Достоевского и Гоголю")
    end
  end

  it "cuts names by default" do
    expect(PiiScrubRu::Configuration.new.cut_names).to be(true)
    expect(described_class.scrub("для Достоевского")).to eq("для [скрыто]")
  end

  it "keeps nil and the empty string" do
    expect(described_class.scrub(nil)).to be_nil
    expect(described_class.scrub("")).to eq("")
  end

  describe "a name with hidden or look-alike characters" do
    let(:soft_hyphen) { 0x00AD.chr(Encoding::UTF_8) }
    let(:zero_width_space) { 0x200B.chr(Encoding::UTF_8) }

    # «Маркерова» with its Cyrillic а and о (or А and О) swapped for the Latin letters.
    def with_latin_look_alikes(word)
      cyrillic = [ 0x0430, 0x043E, 0x0410, 0x041E ].map { |code| code.chr(Encoding::UTF_8) }.join
      word.tr(cyrillic, "aoAO")
    end

    it "finds a name with a soft hyphen or a zero width space inside" do
      expect(described_class.scrub("Позвонить Мар#{soft_hyphen}керову завтра")).to eq("Позвонить [скрыто] завтра")
      expect(described_class.scrub("для Марк#{zero_width_space}ерова")).to eq("для [скрыто]")
    end

    it "finds a name whose short i is typed as i and a combining breve" do
      decomposed = "Достоевски#{0x0438.chr(Encoding::UTF_8)}#{0x0306.chr(Encoding::UTF_8)}"

      expect(described_class.scrub("у #{decomposed} вопрос")).to eq("у [скрыто] вопрос")
    end

    it "finds a name with a stress mark inside or at its end" do
      stress = 0x0301.chr(Encoding::UTF_8)

      expect(described_class.scrub("для Марке#{stress}рова")).to eq("для [скрыто]")
      expect(described_class.scrub("для Маркерова#{stress} срочно")).to eq("для [скрыто] срочно")
    end

    it "finds a Cyrillic name with Latin look-alike letters inside" do
      small = with_latin_look_alikes("Маркерова")
      capital = with_latin_look_alikes("МАРКЕРОВ")

      expect(small).to match(/\p{Latin}/)
      expect(capital).to match(/\p{Latin}/)
      expect(described_class.scrub("для #{small} и #{capital}")).to eq("для [скрыто] и [скрыто]")
    end

    it "keeps the text outside a cut name as it was" do
      text = "скла#{soft_hyphen}д и Мар#{soft_hyphen}керову"

      expect(described_class.scrub(text)).to eq("скла#{soft_hyphen}д и [скрыто]")
    end
  end

  it "finds a name typed with the small yo" do
    yo = 0x0451.chr(Encoding::UTF_8)

    expect(described_class.scrub("для Корол#{yo}ва")).to eq("для [скрыто]")
  end
end
