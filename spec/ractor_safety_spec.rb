# frozen_string_literal: true

require_relative "spec_helper"

RSpec.describe "Ractor safety" do # rubocop:disable RSpec/DescribeClass
  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  let(:previous_adapter) { Lutaml::Model::Config.xml_adapter_type }

  before do
    skip "Ractor is required" unless defined?(Ractor) &&
      Ractor.respond_to?(:new)

    Lutaml::Model::Config.xml_adapter_type = :leptris
  end

  after do
    Lutaml::Model::Config.xml_adapter_type = previous_adapter
  end

  it "parses OMML in a worker Ractor" do
    xml = '<m:oMath xmlns:m="http://schemas.openxmlformats.org/' \
          'officeDocument/2006/math">' \
          "<m:f><m:num><m:r><m:t>a</m:t></m:r></m:num>" \
          "<m:den><m:r><m:t>b</m:t></m:r></m:den></m:f></m:oMath>"
    expected = Omml.parse(xml)

    actual = ractor_value(Ractor.new(xml) do |input|
      document = Omml.parse(input)
      [document.class.name, document.to_xml]
    end)

    expect(actual).to eq([expected.class.name, expected.to_xml])
  end

  it "scopes Context.with and restores the previous context" do
    other = Omml::Context.new
    scoped = Omml::Context.with(other) { Omml::Context.current }

    expect([scoped, Omml::Context.current])
      .to eq([other, Omml::Context.default])
  end

  it "seeds a worker Context with the published registrations" do
    actual = ractor_value(Ractor.new do
      Omml::Context.current
        .state(Omml::Configuration)[:registered_models].size
    end)

    expect(actual).to be > 0
  end

  it "keeps thread-local state to the Context's own scope" do
    Omml.parse('<m:oMath xmlns:m="http://schemas.openxmlformats.org/' \
               'officeDocument/2006/math"><m:r><m:t>a</m:t></m:r></m:oMath>')

    expect(Thread.current.keys.grep(/omml/)).to be_empty
  end

  it "shares the type-substitution declarations as read-only content" do
    aliases = Omml::TypeSubstitutions::GROUPED_ALIASES
    expect(Ractor.shareable?(aliases)).to be(true)

    targets = ractor_value(Ractor.new do
      names = []
      Omml::TypeSubstitutions.each_alias { |_name, target| names << target.name }
      names
    end)

    expect(targets).to include("Omml::Models::UnsignedInt")
  end
end
