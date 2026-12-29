# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to speech-to-text transcription via FAL speech models.
    #
    # The gateway exposes a single audio endpoint, POST /v1/audio/transcriptions,
    # which forwards to the portal's internal FAL SpeechService and bills the
    # developer's DT for the real vendor cost. Like every chat/generation call it
    # is charge-on-error: a failed transcription is never billed.
    class Audio
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Transcribes an audio file to text.
      #
      # The gateway's POST /v1/audio/transcriptions takes a JSON body with an
      # `audio_url` (a data URI or a public https URL); it does **not** accept a
      # multipart file upload. The portal's internal transcription endpoint
      # (which runs the FAL SpeechService) rejects a local path, so the gateway
      # never accepts one — stage the audio somewhere FAL can fetch (e.g. a
      # public https URL or an uploaded file's URL) before calling this.
      #
      # @param model [String] a FAL speech-to-text model id, e.g. "fal/speech/...".
      # @param audio_url [String] data URI or public https URL of the audio file.
      # @param language [String, nil] optional spoken-language hint (max 16 chars).
      # @param prompt [String, nil] optional context prompt (max 500 chars).
      # @param timeout [Integer] request timeout in seconds (server accepts 10..600,
      #   default 300).
      # @return [Hash] the parsed transcription record — `id`, `object`
      #   (`audio.transcription`), `text` (the transcript), `model`, `dt_consumed`
      #   and `created_at`.
      def transcribe(model, audio_url, language: nil, prompt: nil, timeout: 300)
        body = { model: model, audio_url: audio_url, timeout: timeout }
        body[:language] = language if language
        body[:prompt] = prompt if prompt
        @transport.request(:post, "/v1/audio/transcriptions", body: body)
      end
    end
  end
end
