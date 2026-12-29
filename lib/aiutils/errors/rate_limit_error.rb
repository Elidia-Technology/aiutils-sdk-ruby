# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Raised when the caller has exceeded a rate limit (HTTP 429).
    class RateLimitError < AiUtilsError
      # @return [String, nil] the value of the Retry-After response header, if present.
      attr_reader :retry_after

      # @param message [String] the error message.
      # @param status_code [Integer] the HTTP status code (429).
      # @param retry_after [String, nil] the Retry-After header value, if any.
      def initialize(message, status_code: 429, retry_after: nil)
        @retry_after = retry_after
        super(message, status_code: status_code)
      end
    end
  end
end
