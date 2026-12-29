# frozen_string_literal: true

require "faraday"
require "faraday/multipart"
require "json"
require "uri"
require_relative "../errors"
require_relative "../version"

module AiUtils
  module Internal
    # Wraps Faraday with AiUtils's authentication headers, JSON encoding,
    # error classification, and retry-with-backoff policy. Every {Resources}
    # class delegates its HTTP work to an instance of this class.
    class HttpTransport
      API_VERSION = "2026-07-01"
      DEFAULT_BASE_URL = "https://developer-api.aiutils.io"
      DEFAULT_TIMEOUT = 60
      DEFAULT_MAX_RETRIES = 2
      RETRYABLE_STATUSES = [429].freeze

      # @return [String] the base URL requests are sent to.
      attr_accessor :base_url

      # @return [Integer] request timeout, in seconds.
      attr_accessor :timeout

      # @return [Integer] maximum number of retries on 429/5xx responses.
      attr_accessor :max_retries

      # @return [Faraday::Connection, nil] a caller-supplied connection, if any.
      attr_writer :connection

      # @param api_key [String] the AiUtils API key.
      # @param base_url [String] the API base URL.
      # @param timeout [Integer] request timeout, in seconds.
      # @param max_retries [Integer] maximum retries on 429/5xx.
      def initialize(api_key:, base_url: DEFAULT_BASE_URL, timeout: DEFAULT_TIMEOUT, max_retries: DEFAULT_MAX_RETRIES)
        @api_key = api_key
        @base_url = base_url.to_s.chomp("/")
        @timeout = timeout
        @max_retries = max_retries
        @connection = nil
      end

      # @return [Faraday::Connection] the underlying Faraday connection (built lazily).
      def connection
        @connection ||= Faraday.new(request: { timeout: timeout }) do |f|
          f.request :multipart
          f.adapter Faraday.default_adapter
        end
      end

      # Performs a JSON request and returns the parsed response body.
      #
      # @param method [Symbol] :get, :post, :delete, etc.
      # @param path [String] the request path, e.g. "/v1/wallet/balance".
      # @param body [Hash, Array, nil] the request body, JSON-encoded if present.
      # @param query [Hash, nil] query string parameters.
      # @return [Hash, Array, nil] the parsed JSON response body, or nil for empty responses.
      # @raise [AiUtils::Errors::AiUtilsError] on any non-2xx response.
      def request(method, path, body: nil, query: nil)
        url = build_url(path, query)
        with_retries do
          response = connection.public_send(method) do |req|
            req.url url
            apply_headers(req, json: !body.nil?)
            req.body = JSON.generate(body) if body
          end
          handle_response(response)
        end
      end

      # Performs a request and returns the raw (non-JSON) response body,
      # for binary payloads such as PDF invoices.
      #
      # @param method [Symbol] :get, :post, etc.
      # @param path [String] the request path.
      # @return [String] the raw response body.
      # @raise [AiUtils::Errors::AiUtilsError] on any non-2xx response.
      def request_raw(method, path)
        url = build_url(path, nil)
        with_retries do
          response = connection.public_send(method) do |req|
            req.url url
            apply_headers(req, json: false)
          end
          raise_for_status!(response) unless success?(response.status)
          response.body
        end
      end

      # Performs an SSE request and returns the raw response text so the
      # caller can parse it with {SseParser}.
      #
      # @param method [Symbol] :get or :post.
      # @param path [String] the request path.
      # @param body [Hash, nil] the request body, JSON-encoded if present.
      # @return [String] the raw SSE response body.
      # @raise [AiUtils::Errors::AiUtilsError] on any non-2xx response.
      def request_stream(method, path, body: nil)
        url = build_url(path, nil)
        response = connection.public_send(method) do |req|
          req.url url
          apply_headers(req, json: !body.nil?)
          req.headers["Accept"] = "text/event-stream"
          req.body = JSON.generate(body) if body
        end
        raise_for_status!(response) unless success?(response.status)
        response.body
      end

      # Uploads a local file as multipart/form-data.
      #
      # @param path [String] the request path (e.g. "/v1/files").
      # @param file_path [String] path to the local file to upload.
      # @param fields [Hash] additional form fields (e.g. purpose).
      # @return [Hash] the parsed JSON response body.
      # @raise [Errno::ENOENT] if the file does not exist.
      # @raise [AiUtils::Errors::AiUtilsError] on any non-2xx response.
      def upload_file(path, file_path:, fields: {})
        raise Errno::ENOENT, file_path unless File.exist?(file_path)

        url = build_url(path, nil)
        payload = fields.merge(
          file: Faraday::Multipart::FilePart.new(file_path, "application/octet-stream")
        )

        with_retries do
          response = connection.public_send(:post) do |req|
            req.url url
            apply_headers(req, json: false)
            req.body = payload
          end
          handle_response(response)
        end
      end

      private

      def with_retries
        attempt = 0
        loop do
          begin
            return yield
          rescue AiUtils::Errors::AiUtilsError => e
            raise e unless retryable?(e.status_code) && attempt < max_retries

            attempt += 1
            sleep(retry_delay(attempt, e))
          end
        end
      end

      def retryable?(status_code)
        return false if status_code.nil?

        RETRYABLE_STATUSES.include?(status_code) || status_code >= 500
      end

      def retry_delay(attempt, error)
        if error.respond_to?(:retry_after) && error.retry_after
          seconds = Integer(error.retry_after, exception: false)
          return seconds if seconds
        end
        2**(attempt - 1)
      end

      def handle_response(response)
        if success?(response.status)
          parse_json(response.body)
        else
          raise_for_status!(response)
        end
      end

      def raise_for_status!(response)
        detail = extract_error_detail(response.body)
        retry_after = response.headers["retry-after"] || response.headers["Retry-After"]
        raise AiUtils::Errors.classify(response.status, detail, retry_after)
      end

      def success?(status)
        status.between?(200, 299)
      end

      def parse_json(raw_body)
        return nil if raw_body.nil? || raw_body.to_s.strip.empty?

        JSON.parse(raw_body)
      rescue JSON::ParserError
        nil
      end

      def extract_error_detail(raw_body)
        text = raw_body.to_s
        parsed = begin
          JSON.parse(text)
        rescue JSON::ParserError
          nil
        end

        if parsed.is_a?(Hash)
          message = parsed.dig("error", "message")
          return message if message && !message.empty?

          detail = parsed["detail"]
          return detail if detail && !detail.empty?
        end

        return "unknown error" if text.strip.empty?

        text.length > 500 ? text[0...500] : text
      end

      def apply_headers(req, json:)
        req.headers["Authorization"] = "Bearer #{@api_key}"
        req.headers["API-Version"] = API_VERSION
        req.headers["User-Agent"] = "aiutils-ruby/#{AiUtils::VERSION}"
        req.headers["Content-Type"] = "application/json" if json
      end

      def build_url(path, query)
        url = "#{base_url}#{path}"
        return url if query.nil? || query.empty?

        encoded = URI.encode_www_form(query.reject { |_, v| v.nil? })
        "#{url}?#{encoded}"
      end
    end
  end
end
