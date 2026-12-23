# frozen_string_literal: true

require "lutaml/model"

module Omml
  class Error < StandardError; end

  autoload :VERSION, "omml/version"
  autoload :Configuration, "omml/configuration"
  autoload :Context, "omml/context"
  autoload :Errors, "omml/errors"
  autoload :Models, "omml/models"
  autoload :Namespace, "omml/namespace"
  autoload :Parser, "omml/parser"
  autoload :Portable, "omml/portable"
  autoload :TypeSubstitutions, "omml/type_substitutions"
  autoload :WordprocessingNamespace, "omml/wordprocessing_namespace"

  module_function

  def parse(input, context: nil)
    Parser.parse(
      string_input(input),
      context: context || Configuration.context_id,
    )
  end

  def root_name(input)
    Parser.root_name(string_input(input))
  end

  def string_input(input)
    return input if input.is_a?(String)

    raise ArgumentError, "Input must be a String"
  end

  private_class_method :string_input
end

# Register the OMML model tree in its GlobalContext on load (the main
# Ractor): a non-main Ractor then seeds its context snapshot from it and
# never has to register models or touch model class caches. Resolve each
# model's deferred imports here too, so the shareable mapping snapshots
# workers read are complete.
unless RUBY_ENGINE == "opal"
  Omml::Configuration.populate_context!
  omml_context_id = Omml::Configuration.context_id
  Omml::Configuration.registered_models.each_value do |klass|
    next unless klass.is_a?(Class)
    next unless klass.respond_to?(:attributes)
    next unless klass.respond_to?(:publish_ractor_metadata!)

    klass.attributes(omml_context_id)
    klass.publish_ractor_metadata!
  end
end
