# frozen_string_literal: true

require "spec_helper"

RSpec.describe Omml::Native do
  before do
    require_native!
  end

  let(:o_math_xml) do
    '<m:oMath xmlns:m="http://schemas.openxmlformats.org/' \
      'officeDocument/2006/math">' \
      "<m:r><m:t>x+y</m:t></m:r></m:oMath>"
  end

  let(:round_trip_xml) do
    <<~XML.chomp
      <m:oMath xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math">
        <m:r>
          <m:t>x+y</m:t>
        </m:r>
      </m:oMath>
    XML
  end

  it "reports the engine transport ABI version" do
    expect(described_class.abi_version).to eq(1)
  end

  it "reports the engine version" do
    expect(described_class.engine_version).to match(/\A\d+\.\d+\.\d+\z/)
  end

  it "round-trips an OMML document" do
    expect(described_class.round_trip(o_math_xml)).to eq(round_trip_xml)
  end

  it "writes the same bytes as the pure-Ruby model serialization" do
    expect(described_class.round_trip(o_math_xml))
      .to eq(Omml.parse(o_math_xml).to_xml(use_prefix: true))
  end

  it "raises the gem's typed error when the engine refuses a document" do
    expect { described_class.round_trip("<m:oMath") }
      .to raise_error(Omml::Errors::NativeError) do |error|
        expect(error.message).not_to be_empty
      end
  end

  it "raises the gem's typed error for an unsupported root" do
    expect { described_class.round_trip("<x/>") }
      .to raise_error(Omml::Errors::NativeError, /unsupported root/)
  end

  it "round-trips in a worker Ractor" do
    skip "Ractor is required" unless defined?(Ractor) &&
      Ractor.respond_to?(:new)

    native = described_class
    ractor = Ractor.new(o_math_xml, native) do |input, mod|
      mod.round_trip(input)
    end
    actual = ractor.respond_to?(:value) ? ractor.value : ractor.take

    expect(actual).to eq(round_trip_xml)
  end

  it "keeps Omml.parse on the pure-Ruby lutaml model" do
    expect(Omml.parse(o_math_xml)).to be_a(Omml::Models::OMath)
  end
end
