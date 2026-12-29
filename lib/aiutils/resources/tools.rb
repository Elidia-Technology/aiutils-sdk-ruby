# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the tools API.
    class Tools
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Lists all tool genres available on the platform.
      #
      # @return [Array<Hash>] the list of tool genres.
      def genres
        result = @transport.request(:get, "/v1/tools/genres")
        result["genres"] || []
      end

      # Runs a tool by slug with the given inputs.
      #
      # @param slug [String] the tool slug.
      # @param inputs [Hash] the tool inputs.
      # @return [Hash] the parsed tool execution result.
      def execute(slug, inputs = {})
        @transport.request(:post, "/v1/tools/#{slug}/execute", body: { inputs: inputs })
      end
    end
  end
end
