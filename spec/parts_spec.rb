require "spec_helper"

RSpec.describe "PiiScrubRu parts" do
  describe PiiScrubRu::ProcessCache do
    it "computes once and returns the stored value" do
      calls = 0
      2.times { described_class.fetch(:probe) { calls += 1 } }

      expect(calls).to eq(1)
    end

    it "computes again after the time to live" do
      calls = 0
      described_class.fetch(:probe, ttl: 0) { calls += 1 }
      described_class.fetch(:probe, ttl: 0) { calls += 1 }

      expect(calls).to eq(2)
    end

    it "computes again after reset!" do
      calls = 0
      described_class.fetch(:probe) { calls += 1 }
      described_class.reset!
      described_class.fetch(:probe) { calls += 1 }

      expect(calls).to eq(2)
    end

    it "lets one cached computation read another" do
      value = described_class.fetch(:outer) { described_class.fetch(:inner) { 2 } * 3 }

      expect(value).to eq(6)
    end

    it "keeps the old value for other threads while one thread rebuilds" do
      described_class.fetch(:slow) { :old }
      started = Queue.new
      release = Queue.new
      rebuilder = Thread.new do
        described_class.fetch(:slow, ttl: 0) do
          started << true
          release.pop
          :new
        end
      end
      started.pop

      expect(described_class.fetch(:slow, ttl: 0) { :other }).to eq(:old)
      release << true
      expect(rebuilder.value).to eq(:new)
    end
  end

  describe PiiScrubRu::Normalize do
    it "downcases, joins spaces, reads the yo as e and every dash as a hyphen" do
      yo = 0x0451.chr(Encoding::UTF_8)
      en_dash = 0x2013.chr(Encoding::UTF_8)

      expect(described_class.call("  Корол#{yo}в #{en_dash}  А ")).to eq("королев - а")
    end
  end

  describe PiiScrubRu::Words do
    {
      "Паспорт_Иванов.pdf" => %w[Паспорт Иванов pdf],
      "ИвановИИ" => %w[Иванов ИИ],
      "Иванов-1 и ООО" => %w[Иванов и ООО],
      "ivanov_passport" => %w[ivanov passport]
    }.each do |text, words|
      it "splits #{text.inspect}" do
        expect(described_class.split(text)).to eq(words)
      end
    end
  end

  describe PiiScrubRu::Transliteration do
    it "spells a Cyrillic word in Latin letters" do
      expect(described_class.latin("маркеров")).to eq("markerov")
    end

    it "gives the common spellings of one name one skeleton" do
      skeletons = %w[yuliya iuliia julia yulia].map { |word| described_class.skeleton(word) }

      expect(skeletons.uniq).to eq([ described_class.skeleton(described_class.latin("юлия")) ])
    end
  end

  describe PiiScrubRu::CaseForms do
    it "joins the table's forms and petrovich's forms in both genders" do
      forms = described_class.of("петрова", :surname)

      expect(forms).to include("петровой", "петрову", "петровы")
    end

    it "gives the instrumental of a surname in -ич" do
      expect(described_class.of("абрамович", :surname)).to include("абрамовичем")
    end
  end

  describe PiiScrubRu::NameDictionary do
    it "takes a two-letter surname and leaves out a two-letter first name" do
      dictionary = described_class.new(
        entries: [ PiiScrubRu::NameEntry.surname("Ли"), PiiScrubRu::NameEntry.first("Ян") ], first_names: Set.new
      )

      expect(dictionary.name_word?("Ли")).to be(true)
      expect(dictionary.name_word?("Ян")).to be(false)
    end

    it "reads a full name in any letter case or with initials" do
      expect(described_class.full_name_shape?("ИВАНОВ ИВАН ИВАНОВИЧ")).to be(true)
      expect(described_class.full_name_shape?("Иванов И.И.")).to be(true)
      expect(described_class.full_name_shape?("Отдел продаж")).to be(false)
    end
  end
end
