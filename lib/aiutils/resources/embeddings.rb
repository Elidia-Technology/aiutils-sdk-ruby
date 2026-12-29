# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the embeddings API.
    class Embeddings
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Generates embeddings for the given input.
      #
      # @param request [Hash] the embedding request, e.g. `{ model: "...", input: "text" }`.
      # @return [Hash] the parsed embedding response.
      def create(request)
        @transport.request(:post, "/v1/embeddings", body: request)
      end
    end
  end
end
