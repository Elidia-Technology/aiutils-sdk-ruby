# frozen_string_literal: true

require_relative "internal/http_transport"
require_relative "resources"

module AiUtils
  # The main entry point for the AiUtils Developer API.
  #
  # @example Basic usage
  #   client = AiUtils::Client.new("ak-dev-YOUR_KEY")
  #   response = client.chat.create(model: "gpt-4o", messages: [{ role: "user", content: "Hi" }])
  #
  # @example Block configuration form
  #   client = AiUtils::Client.new("ak-dev-YOUR_KEY") do |c|
  #     c.base_url = "https://custom-gateway.example.com"
  #     c.timeout = 120
  #     c.max_retries = 3
  #   end
  class Client
    # @return [Audio] the audio transcription namespace.
    attr_reader :audio
    # @return [ChatCompletions] the chat completions namespace.
    attr_reader :chat
    # @return [Images] the image generation namespace.
    attr_reader :images
    # @return [Embeddings] the embeddings namespace.
    attr_reader :embeddings
    # @return [Generations] the async media generation namespace.
    attr_reader :generations
    # @return [Models] the model catalog/pricing namespace.
    attr_reader :models
    # @return [Wallet] the DT wallet namespace.
    attr_reader :wallet
    # @return [Billing] the billing/checkout namespace.
    attr_reader :billing
    # @return [Webhooks] the webhooks namespace.
    attr_reader :webhooks
    # @return [Files] the files namespace.
    attr_reader :files
    # @return [Tools] the tools namespace.
    attr_reader :tools
    # @return [Batch] the batch namespace.
    attr_reader :batch
    # @return [Teams] the teams namespace.
    attr_reader :teams
    # @return [Usage] the usage/analytics namespace.
    attr_reader :usage
    # @return [Referrals] the referrals namespace.
    attr_reader :referrals
    # @return [Account] the account identity/audit/notifications namespace.
    attr_reader :account
    # @return [Vault] the file vault subscription namespace.
    attr_reader :vault
    # @return [Rag] the RAG collections/search namespace.
    attr_reader :rag
    # @return [Messages] the Anthropic Messages namespace.
    attr_reader :messages
    # @return [Quantum] the quantum computing namespace.
    attr_reader :quantum

    # @return [Internal::HttpTransport] the underlying HTTP transport (advanced use only).
    attr_reader :transport

    # @param api_key [String] the AiUtils API key.
    # @param base_url [String] the API base URL (default: production gateway).
    # @param timeout [Integer] request timeout, in seconds (default 60).
    # @param max_retries [Integer] maximum retries on 429/5xx responses (default 2).
    # @yieldparam client [Client] this client, for further configuration.
    def initialize(
      api_key,
      base_url: Internal::HttpTransport::DEFAULT_BASE_URL,
      timeout: Internal::HttpTransport::DEFAULT_TIMEOUT,
      max_retries: Internal::HttpTransport::DEFAULT_MAX_RETRIES
    )
      @transport = Internal::HttpTransport.new(
        api_key: api_key,
        base_url: base_url,
        timeout: timeout,
        max_retries: max_retries
      )

      @audio = Resources::Audio.new(@transport)
      @chat = Resources::ChatCompletions.new(@transport)
      @images = Resources::Images.new(@transport)
      @embeddings = Resources::Embeddings.new(@transport)
      @generations = Resources::Generations.new(@transport)
      @models = Resources::Models.new(@transport)
      @wallet = Resources::Wallet.new(@transport)
      @billing = Resources::Billing.new(@transport)
      @webhooks = Resources::Webhooks.new(@transport)
      @files = Resources::Files.new(@transport)
      @tools = Resources::Tools.new(@transport)
      @batch = Resources::Batch.new(@transport)
      @teams = Resources::Teams.new(@transport)
      @usage = Resources::Usage.new(@transport)
      @referrals = Resources::Referrals.new(@transport)
      @account = Resources::Account.new(@transport)
      @vault = Resources::Vault.new(@transport)
      @rag = Resources::Rag.new(@transport)
      @messages = Resources::Messages.new(@transport)
      @quantum = Resources::Quantum.new(@transport)

      yield self if block_given?
    end

    # @return [String] the current API base URL.
    def base_url
      @transport.base_url
    end

    # @param value [String] a new API base URL.
    def base_url=(value)
      @transport.base_url = value
    end

    # @return [Integer] the current request timeout, in seconds.
    def timeout
      @transport.timeout
    end

    # @param value [Integer] a new request timeout, in seconds.
    def timeout=(value)
      @transport.timeout = value
    end

    # @return [Integer] the current maximum retry count.
    def max_retries
      @transport.max_retries
    end

    # @param value [Integer] a new maximum retry count.
    def max_retries=(value)
      @transport.max_retries = value
    end
  end
end
