# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Raised when the API key is missing, invalid, or expired (HTTP 401).
    class AuthenticationError < AiUtilsError
    end
  end
end
