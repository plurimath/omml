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
end
