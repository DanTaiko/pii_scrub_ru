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
    "лизинг и аренда" => "лизинг и аренда"
  }.each do |text, expected|
    it "turns #{text.inspect} into #{expected.inspect}" do
      expect(described_class.scrub(text)).to eq(format(expected, h: "[скрыто]"))
    end
  end

  it "keeps nil and the empty string" do
    expect(described_class.scrub(nil)).to be_nil
    expect(described_class.scrub("")).to eq("")
  end

  it "finds a name typed with the small yo" do
    yo = 0x0451.chr(Encoding::UTF_8)

    expect(described_class.scrub("для Корол#{yo}ва")).to eq("для [скрыто]")
  end
end
