# frozen_string_literal: true

require_relative "aiutils_error"

module AiUtils
  module Errors
    # Generic API error for any 4xx/5xx response not covered by a more
    # specific error class.
    class ApiError < AiUtilsError
    end
  end
end
