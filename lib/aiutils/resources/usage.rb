# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the usage and analytics API.
    class Usage
      DEFAULT_DAYS = 30
      DEFAULT_TOP_ENDPOINTS_LIMIT = 10

      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns a page of individual API request log entries.
      #
      # @param limit [Integer, nil] the maximum number of entries to return.
      # @param model [String, nil] filter by model ID.
      # @param status [String, Integer, nil] filter by HTTP status.
      # @param after [String, nil] a pagination cursor.
      # @return [Hash] the parsed usage request list.
      def requests(limit: nil, model: nil, status: nil, after: nil)
        query = { limit: limit, model: model, status: status, after: after }.compact
        @transport.request(:get, "/v1/usage/requests", query: query)
      end

      # Returns per-key usage totals over the given number of days.
      #
      # @param days [Integer] the reporting window, in days (default 30).
      # @return [Hash] the parsed key usage report.
      def by_key(days: DEFAULT_DAYS)
        days = DEFAULT_DAYS if days.nil? || days <= 0
        @transport.request(:get, "/v1/usage/by-key", query: { days: days })
      end

      # Returns daily usage analytics over the given number of days.
      #
      # @param days [Integer] the reporting window, in days (default 30).
      # @return [Hash] the parsed daily analytics.
      def analytics_daily(days: DEFAULT_DAYS)
        days = DEFAULT_DAYS if days.nil? || days <= 0
        @transport.request(:get, "/v1/usage/analytics/daily", query: { days: days })
      end

      # Returns usage analytics grouped by model over the given number of days.
      #
      # @param days [Integer] the reporting window, in days (default 30).
      # @return [Hash] the parsed by-model analytics.
      def analytics_by_model(days: DEFAULT_DAYS)
        days = DEFAULT_DAYS if days.nil? || days <= 0
        @transport.request(:get, "/v1/usage/analytics/by-model", query: { days: days })
      end

      # Returns usage analytics grouped by provider over the given number of days.
      #
      # @param days [Integer] the reporting window, in days (default 30).
      # @return [Hash] the parsed by-provider analytics.
      def analytics_by_provider(days: DEFAULT_DAYS)
        days = DEFAULT_DAYS if days.nil? || days <= 0
        @transport.request(:get, "/v1/usage/analytics/by-provider", query: { days: days })
      end

      # Returns the top endpoints by usage over the given number of days.
      #
      # @param days [Integer] the reporting window, in days (default 30).
      # @param limit [Integer] the maximum number of endpoints to return (default 10).
      # @return [Hash] the parsed top-endpoints analytics.
      def analytics_top_endpoints(days: DEFAULT_DAYS, limit: DEFAULT_TOP_ENDPOINTS_LIMIT)
        days = DEFAULT_DAYS if days.nil? || days <= 0
        limit = DEFAULT_TOP_ENDPOINTS_LIMIT if limit.nil? || limit <= 0
        @transport.request(:get, "/v1/usage/analytics/top-endpoints", query: { days: days, limit: limit })
      end
    end
  end
end
