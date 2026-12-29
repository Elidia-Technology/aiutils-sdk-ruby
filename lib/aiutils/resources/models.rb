# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the model catalog and pricing APIs.
    class Models
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns available models, optionally filtered and paginated.
      #
      # @param params [Hash] optional filters: `:category`, `:vendor`, `:search`, `:page`, `:page_size`.
      # @return [Hash] the parsed model list response.
      def list(params = {})
        query = {
          category: params[:category],
          vendor: params[:vendor],
          search: params[:search],
          page: params[:page],
          page_size: params[:page_size]
        }.compact
        @transport.request(:get, "/v1/models", query: query)
      end

      # Returns detailed information, including input/output schema, for a single model.
      #
      # @param id [String] the model ID.
      # @return [Hash] the parsed model detail response.
      def get(id)
        @transport.request(:get, "/v1/models/#{id}")
      end

      # Estimates the DT/USD cost of running a model with the given parameters.
      #
      # @param model [String] the model ID.
      # @param params [Hash] the model parameters to estimate cost for.
      # @return [Hash] the parsed pricing estimate.
      def pricing(model, params = {})
        @transport.request(:post, "/v1/pricing/estimate", body: { model: model, parameters: params })
      end

      # Returns the per-unit catalog price card for one model from
      # GET /v1/models/{model_id}/pricing. Unlike `#pricing`, which estimates
      # DT for a specific request, this reads the model's catalog pricing
      # directly and needs no request parameters.
      #
      # @param id [String] the model ID.
      # @return [Hash] the parsed catalog pricing response.
      def get_pricing(id)
        @transport.request(:get, "/v1/models/#{id}/pricing")
      end
    end
  end
end
