# frozen_string_literal: true

module AiUtils
  module Errors
    # Base error for all AiUtils SDK errors. Every error raised by this SDK
    # is a subclass of {AiUtilsError}, so callers can rescue it as a catch-all.
    class AiUtilsError < StandardError
      # @return [String] the human-readable error message returned by the API.
      attr_reader :message

      # @return [Integer, nil] the HTTP status code that produced this error, if any.
      attr_reader :status_code

      # @param message [String] the error message.
      # @param status_code [Integer, nil] the HTTP status code, if any.
      def initialize(message, status_code: nil)
        @message = message
        @status_code = status_code
        super(to_s)
      end

      # @return [String] a formatted "aiutils: <message> (HTTP <code>)" string.
      def to_s
        if status_code
          "aiutils: #{message} (HTTP #{status_code})"
        else
          "aiutils: #{message}"
        end
      end
    end
  end
end
