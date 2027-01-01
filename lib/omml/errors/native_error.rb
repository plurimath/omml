# frozen_string_literal: true

module Omml
  module Errors
    # The native engine (omml-rs through magnus) refused the document: it
    # is not well-formed XML or its root is not OMML. The message is the
    # engine's.
    class NativeError < BaseError
    end
  end
end
