# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Raised when the API key does not have the scope, role, or IP allowlist
    # membership required for the request (HTTP 403).
    class ForbiddenError < AiUtilsError
    end
  end
end
