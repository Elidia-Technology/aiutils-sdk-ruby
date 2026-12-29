# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the image generation API.
    class Images
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Generates one or more images from a text prompt.
      #
      # @param request [Hash] the image request, e.g. `{ model: "...", prompt: "...", n: 1 }`.
      # @return [Hash] the parsed image generation response.
      def generate(request)
        @transport.request(:post, "/v1/images/generations", body: request)
      end
    end
  end
end
