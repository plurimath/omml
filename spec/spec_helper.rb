# frozen_string_literal: true

require "omml"

# The XML adapters the spec matrix runs under: moxml's two supported engines.
# The gemspec carries no adapter dependency: they arrive through lutaml,
# whose resolver also auto-detects one for an unpinned run.
#
# Tag an example `skip_adapters: %i[leptris]` to exempt it from one adapter;
# the reason belongs in a comment above the example.
OMML_XML_ADAPTERS = %i[nokogiri leptris].freeze

def describe_per_adapter(name, subject: name, **metadata)
  OMML_XML_ADAPTERS.each do |adapter|
    RSpec.describe(subject, "with the #{adapter} adapter", **metadata) do
      before do |example|
        if Array(example.metadata[:skip_adapters]).include?(adapter)
          skip("not supported on the #{adapter} adapter")
        end

        Lutaml::Model::Config.xml_adapter_type = adapter
      end

      it_behaves_like name
    end
  end
end

module NativeHelpers
  # Native-tier examples run wherever the magnus extension loads. With
  # OMML_REQUIRE_NATIVE=1 (set in CI) a missing extension fails instead
  # of skipping.
  def require_native!
    return if Omml::Native.available?

    unavailable = "the Omml native extension is unavailable"
    raise unavailable if ENV["OMML_REQUIRE_NATIVE"] == "1"

    skip "#{unavailable} on #{RUBY_PLATFORM}"
  end
end

RSpec.configure do |config|
  config.include NativeHelpers
  # Baseline for specs that do not vary by adapter, matching mml and
  # plurimath. Without it those specs inherit whichever adapter the previous
  # example left set.
  config.before { Lutaml::Model::Config.xml_adapter_type = :nokogiri }

  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
end
