# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Raised when the developer's wallet does not have enough DT balance to
    # complete the request (HTTP 402).
    class InsufficientDtError < AiUtilsError
    end
  end
end
