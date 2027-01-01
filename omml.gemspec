# frozen_string_literal: true

require_relative "lib/omml/version"

Gem::Specification.new do |spec|
  spec.name = "omml"
  spec.version = Omml::VERSION
  spec.authors = ["Ribose Inc."]
  spec.email = ["open.source@ribose.com"]

  spec.summary = "OMML (Office Math Markup Language) parser by Plurimath."
  spec.description = <<~DESCRIPTION
    OMML (Office Math Markup Language) parser and builder used in Plurimath.
    The native engine is the omml-rs crate through a magnus extension; the
    pure-Ruby lutaml model serves when the extension is absent.
  DESCRIPTION

  spec.homepage = "https://github.com/plurimath/omml"
  spec.license = "BSD-2-Clause"

  spec.required_ruby_version = Gem::Requirement.new(">= 3.0.0")

  # What the gem reads at run time (the models and the portable OMML
  # declarations), its documentation, the extension the ruby-platform gem
  # compiles on install, and the Rust manifests that build pins.
  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["lib/**/*.rb", "model/portable/**/*", "ext/omml_native/**/*",
        "Cargo.toml", "Cargo.lock", "README.adoc", "CODE_OF_CONDUCT.md"]
      .select { |f| File.file?(f) }
      .reject { |f| f.include?("/target/") || f.start_with?("target/") }
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Rust extension
  spec.extensions = ["ext/omml_native/extconf.rb"]

  spec.add_dependency "lutaml", "~> 0.12.53"
  # Owner call to forward-pin the 0.6 series.
  spec.add_dependency "moxml", "~> 0.6.1"
  # Required for the Rust extension
  spec.add_dependency "rb_sys", "~> 0.9.39"

  spec.metadata["rubygems_mfa_required"] = "true"
end
