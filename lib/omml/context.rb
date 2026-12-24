# frozen_string_literal: true

module Omml
  # The per-Ractor operating state that is not global read-only content:
  # the model registry (class => id declarations) and the memoized cast
  # values of the Token/EnumString subclasses.
  #
  # Contexts are never shared between Ractors: a worker Ractor seeds its
  # Context from the snapshot the main Ractor published
  # (publish_snapshot!), which carries only shareable values (symbols and
  # class references).
  class Context
    SCOPE_KEY = :omml_context_scope
    DEFAULT_KEY = :omml_default_context
    DEFAULT_LOCK = Mutex.new

    class << self
      # The Context in effect: the innermost Context.with binding, else the
      # Ractor's default Context.
      def current
        Thread.current[SCOPE_KEY] || default
      end

      def with(context)
        previous = Thread.current[SCOPE_KEY]
        Thread.current[SCOPE_KEY] = context
        yield context
      ensure
        Thread.current[SCOPE_KEY] = previous
      end

      def default
        if main_ractor?
          DEFAULT_LOCK.synchronize { @default ||= new }
        else
          Ractor.current[DEFAULT_KEY] ||= from_snapshot(snapshot)
        end
      end

      def main_ractor?
        !defined?(Ractor) || Ractor.current == Ractor.main
      end

      # Explicitly useful and safe sharing: the main Ractor's registries
      # (shareable values only), for workers spawned afterwards.
      def publish_snapshot!
        return nil unless main_ractor? && defined?(@default) && @default

        @snapshot = @default.snapshot
        nil
      end

      def snapshot
        @snapshot
      end

      def from_snapshot(snapshot)
        context = new
        context.load_snapshot(snapshot) if snapshot
        context
      end

      # Deep-freezes +value+ so that it can be read from non-main Ractors.
      def share(value)
        defined?(Ractor) ? Ractor.make_shareable(value) : value
      end
    end

    def initialize
      @lock = Mutex.new
      @states = {}.compare_by_identity
      @values = {}
    end

    # The per-owner state hash, keyed by the owning module.
    def state(owner)
      @lock.synchronize { @states[owner] ||= {} }
    end

    # The per-Ractor value for +key+, computed once, deep-frozen (derived
    # from read-only content such as the VALUES constants).
    def fetch(key)
      @lock.synchronize do
        return @values[key] if @values.key?(key)

        @values[key] = Context.share(yield)
      end
    end

    # A frozen, shareable copy of the per-owner state for workers.
    def snapshot
      copy = @lock.synchronize { copy_state(@states) }
      Context.share(copy)
    end

    # Seed this Context from a published snapshot (copies the inner hashes
    # so the worker can still add registrations of its own).
    def load_snapshot(snapshot)
      @lock.synchronize do
        @states = copy_state(snapshot)
      end
    end

    private

    def copy_state(state)
      state.to_h do |owner, values|
        [owner, copy_values(values)]
      end
    end

    def copy_values(values)
      values.to_h do |key, value|
        [key, value.is_a?(Hash) ? value.dup : value]
      end
    end
  end
end
