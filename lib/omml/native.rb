# frozen_string_literal: true

module Omml
  # The MRI native tier: the platform gem's compiled extension defines
  # `abi_version`, `engine_version` and `round_trip` on this module through
  # magnus (omml-rs's `ruby` feature); this Ruby side lazily loads the
  # extension, reports availability and raises the gem's own error for an
  # engine refusal. When the extension is absent (a source install without
  # a Rust toolchain, or an engine without C-extension support), the
  # pure-Ruby lutaml model serves every Omml.parse instead.
  module Native
    # What an engine call raises when the extension is not loaded.
    UNAVAILABLE_MESSAGE =
      "The Omml native extension is not available on #{RUBY_PLATFORM}".freeze

    # The transport surface without an extension: every engine call fails
    # with the gem's own error instead of NoMethodError.
    module UnavailableTransport
      def abi_version
        raise Errors::NativeError, UNAVAILABLE_MESSAGE
      end

      def engine_version
        raise Errors::NativeError, UNAVAILABLE_MESSAGE
      end

      def round_trip(_input)
        raise Errors::NativeError, UNAVAILABLE_MESSAGE
      end
    end

    extend UnavailableTransport

    # The public transport surface. The magnus module functions keep their
    # engine names, and these regular `def` methods (callable from worker
    # Ractors, unlike block-defined methods) carry the gem's error
    # contract: a refusal raises Omml::Errors::NativeError rather than the
    # engine's RuntimeError.
    module Transport
      def abi_version
        engine_abi_version
      end

      def engine_version
        engine_engine_version
      end

      def round_trip(input)
        engine_round_trip(input)
      rescue RuntimeError => e
        raise Errors::NativeError, e.message
      end
    end

    class << self
      # First call performs the lazy extension load: binding the statically
      # linked engine costs on startup, and `require "omml"` must stay
      # cheap for consumers that only configure up front.
      def available?
        native_load!
        extension_loaded?
      end

      def extension_loaded?
        native_load! == :loaded
      end

      private

      def native_load!
        state = Omml::Context.current.state(Native)
        state[:native_state] ||= load_extension
      end

      # rake-compiler installs the extension under the running Ruby's
      # version directory; a source install puts it on the load path flat.
      def load_extension
        return :loaded if transport_installed?

        require_extension
        install_transport
        :loaded
      rescue LoadError
        :unavailable
      rescue StandardError => e
        raise unless ractor_unsafe?(e)

        :unavailable
      end

      def require_extension
        require "omml/#{RUBY_VERSION.split('.').take(2).join('.')}/omml_native"
      rescue LoadError
        require "omml/omml_native"
      end

      def transport_installed?
        singleton_class.private_method_defined?(:engine_round_trip)
      end

      def install_transport
        alias_transport_methods
        remove_engine_methods
        extend Transport
      end

      def alias_transport_methods
        singleton_class.alias_method(:engine_abi_version, :abi_version)
        singleton_class.alias_method(:engine_engine_version, :engine_version)
        singleton_class.alias_method(:engine_round_trip, :round_trip)
        singleton_class.send(:private, :engine_abi_version,
                             :engine_engine_version, :engine_round_trip)
      end

      def remove_engine_methods
        %i[abi_version engine_version round_trip].each do |name|
          singleton_class.send(:remove_method, name)
        end
      end

      def ractor_unsafe?(error)
        (defined?(Ractor::IsolationError) &&
          error.is_a?(Ractor::IsolationError)) ||
          (defined?(Ractor::UnsafeError) &&
            error.is_a?(Ractor::UnsafeError))
      end
    end

    # The transport functions exist once the extension loads, so the first
    # reference to this module loads it; a platform without the extension
    # keeps the pure-Ruby lutaml model.
    available?
  end
end
