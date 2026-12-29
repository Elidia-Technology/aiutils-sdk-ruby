# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Raised when the upstream AI provider (OpenAI, Anthropic, Replicate, etc.)
    # returns an error or is temporarily unavailable (HTTP 502/503).
    class ProviderError < AiUtilsError
    end
  end
end
