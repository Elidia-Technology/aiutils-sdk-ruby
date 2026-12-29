# frozen_string_literal: true

require "json"

module AiUtils
  module Internal
    # A single parsed server-sent event.
    SseEvent = Struct.new(:data, :done) do
      # @return [Boolean] true if this event carries no payload (a comment/blank line).
      def empty?
        data.nil? && !done
      end
    end

    # Parses a raw SSE (text/event-stream) body into a sequence of events.
    #
    # AiUtils streams use the `data: <json>\n\n` convention terminated by a
    # final `data: [DONE]\n\n` sentinel, matching the OpenAI-style SSE format.
    class SseParser
      # Parses a complete SSE response body and yields each event's decoded
      # JSON payload (a Hash) to the given block. Comment lines (starting with
      # `:`), blank lines, and the terminal `[DONE]` sentinel are skipped
      # transparently. Lines that fail to parse as JSON are skipped.
      #
      # @param raw_body [String] the full SSE response body.
      # @yieldparam payload [Hash] the decoded JSON payload of each event.
      # @return [void]
      def self.each_event(raw_body)
        return enum_for(:each_event, raw_body) unless block_given?

        raw_body.each_line do |line|
          line = line.chomp
          next if line.empty? || line.start_with?(":")
          next unless line.start_with?("data: ") || line.start_with?("data:")

          data = line.sub(/\Adata:\s?/, "")
          break if data == "[DONE]"

          begin
            payload = JSON.parse(data)
          rescue JSON::ParserError
            next
          end

          yield payload
        end
      end
    end
  end
end
