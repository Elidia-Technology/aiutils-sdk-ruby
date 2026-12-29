# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the files API.
    class Files
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Returns all files previously uploaded by the developer.
      #
      # @return [Array<Hash>] the list of uploaded files.
      def list
        result = @transport.request(:get, "/v1/files")
        files = result["files"]
        return files if files && !files.empty?

        result["data"] || []
      end

      # Uploads a local file for use with other API endpoints.
      #
      # @param file_path [String] path to the local file to upload.
      # @param purpose [String] the intended purpose of the file.
      # @return [Hash] the parsed file object.
      def upload(file_path, purpose)
        @transport.upload_file("/v1/files", file_path: file_path, fields: { purpose: purpose })
      end

      # Returns research decks this account has published, newest first.
      #
      # @param limit [Integer] the maximum number of artifacts to return.
      # @return [Array<Hash>] the published research decks.
      def artifacts(limit: 50)
        result = @transport.request(:get, "/v1/artifacts", query: { limit: limit })
        result["artifacts"]
      end

      # Full record for one file (GET /v1/files/{id}). Owner-scoped.
      #
      # @param file_id [String] the file's id.
      # @return [Hash] the file metadata.
      def metadata(file_id)
        @transport.request(:get, "/v1/files/#{file_id}")
      end

      # A file's ORIGINAL bytes. Decryption and decompression happen
      # server-side and the checksum is verified before the bytes are
      # returned, so the result is byte-identical to what was uploaded.
      #
      # @param file_id [String] the file's id.
      # @return [String] the raw file bytes.
      def download(file_id)
        @transport.request_raw(:get, "/v1/files/#{file_id}/content")
      end

      # Deletes a file and releases any vault space it held.
      #
      # @param file_id [String] the file's id.
      # @return [Hash] the delete confirmation ({ "id" => ..., "deleted" => true }).
      def delete(file_id)
        @transport.request(:delete, "/v1/files/#{file_id}")
      end
    end
  end
end
