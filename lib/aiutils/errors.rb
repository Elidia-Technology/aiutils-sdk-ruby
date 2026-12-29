# frozen_string_literal: true

require_relative "errors/aiutils_error"
require_relative "errors/authentication_error"
require_relative "errors/insufficient_dt_error"
require_relative "errors/forbidden_error"
require_relative "errors/rate_limit_error"
require_relative "errors/provider_error"
require_relative "errors/api_error"

module AiUtils
  module Errors
    # Maps an HTTP status code to the appropriate {AiUtilsError} subclass.
    #
    # @param status_code [Integer] the HTTP status code.
    # @param message [String] the extracted error message/detail.
    # @param retry_after [String, nil] the Retry-After header value, if any.
    # @return [AiUtilsError] an instance of the appropriate error subclass.
    def self.classify(status_code, message, retry_after = nil)
      case status_code
      when 401
        AuthenticationError.new(message, status_code: 401)
      when 402
        InsufficientDtError.new(message, status_code: 402)
      when 403
        ForbiddenError.new(message, status_code: 403)
      when 429
        RateLimitError.new(message, status_code: 429, retry_after: retry_after)
      when 502, 503
        ProviderError.new(message, status_code: status_code)
      else
        ApiError.new(message, status_code: status_code)
      end
    end
  end
end
