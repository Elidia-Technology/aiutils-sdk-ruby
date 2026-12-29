# frozen_string_literal: true

module AiUtils
  module Resources
    # Provides access to the RAG API — collections, ingestion, hybrid search
    # over the developer's chunks, and the platform's curated corpora.
    class Rag
      # @param transport [AiUtils::Internal::HttpTransport] the shared HTTP transport.
      def initialize(transport)
        @transport = transport
      end

      # Creates a collection, or returns the existing one with that name.
      #
      # @param name [String] the collection name.
      # @param kind [String] the collection kind (user, self_learning, admin).
      # @param description [String, nil] an optional description.
      # @return [Hash] the parsed collection.
      def create_collection(name, kind: "user", description: nil)
        @transport.request(:post, "/v1/rag/collections", body: {
          name: name, kind: kind, description: description
        })
      end

      # Lists the developer's collections with document and chunk counts.
      #
      # @return [Array<Hash>] the developer's collections.
      def list_collections
        result = @transport.request(:get, "/v1/rag/collections")
        result["collections"]
      end

      # Deletes a collection and all its contents.
      #
      # @param name [String] the collection name.
      # @return [Hash] the parsed deletion result.
      def delete_collection(name)
        @transport.request(:delete, "/v1/rag/collections/#{name}")
      end

      # Chunks, embeds, and stores content in a collection.
      #
      # @param collection [String] the collection to ingest into.
      # @param content [String] the content to ingest.
      # @param title [String, nil] an optional title.
      # @param source_type [String] the source type (text, file, url, dataset).
      # @param source_ref [String, nil] an optional source reference.
      # @param kind [String] the collection kind to create if needed (user, self_learning, admin).
      # @param meta [Hash, nil] optional metadata.
      # @return [Hash] the parsed ingest result.
      def ingest(collection:, content:, title: nil, source_type: "text", source_ref: nil, kind: "user", meta: nil)
        @transport.request(:post, "/v1/rag/ingest", body: {
          collection: collection, content: content, title: title,
          source_type: source_type, source_ref: source_ref, kind: kind, meta: meta
        })
      end

      # Hybrid search over the developer's chunks. Returns chunks with scores,
      # never a synthesized answer.
      #
      # @param query [String] the search query.
      # @param collection [String, nil] restrict to one collection, or all.
      # @param top_k [Integer] the number of results to return.
      # @param semantic_weight [Float] the semantic vs keyword weight.
      # @param rerank [Boolean] reorder results with the cross-encoder.
      # @param include_self_learning [Boolean] also search self-learning data.
      # @return [Array<Hash>] the matching chunks, with scores.
      def search(query, collection: nil, top_k: 5, semantic_weight: 0.7, rerank: false, include_self_learning: false)
        result = @transport.request(:post, "/v1/rag/search", body: {
          query: query, collection: collection, top_k: top_k,
          semantic_weight: semantic_weight, rerank: rerank,
          include_self_learning: include_self_learning
        })
        result["results"]
      end

      # Lists the platform's curated corpora, optionally filtered to one family.
      #
      # @param family [String, nil] filter to one family, e.g. "legal".
      # @param samples [Boolean] include a real excerpt from each corpus.
      # @return [Array<Hash>] the platform's curated corpora.
      def corpora(family: nil, samples: false)
        query = { family: family, samples: samples ? true : nil }.compact
        result = @transport.request(:get, "/v1/rag/corpora", query: query)
        result["corpora"]
      end

      # Semantic search across the named platform corpora.
      #
      # @param query [String] the search query.
      # @param corpora [Array<String>] which corpora to search.
      # @param top_k [Integer] the number of results to return.
      # @param min_similarity [Float] drop hits below this cosine similarity.
      # @return [Hash] the parsed search result.
      # @raise [ArgumentError] if corpora is empty.
      def search_corpora(query, corpora:, top_k: 8, min_similarity: 0.0)
        raise ArgumentError, "corpora must not be empty" if corpora.nil? || corpora.empty?

        @transport.request(:post, "/v1/rag/corpora/search", body: {
          query: query, corpora: corpora, top_k: top_k, min_similarity: min_similarity
        })
      end

      # Lists ingested documents, optionally filtered to one collection.
      #
      # @param collection [String, nil] filter by collection.
      # @return [Array<Hash>] the ingested documents.
      def list_documents(collection: nil)
        query = { collection: collection }.compact
        result = @transport.request(:get, "/v1/rag/documents", query: query)
        result["documents"]
      end

      # Deletes one document and its chunks.
      #
      # @param document_id [String] the document UUID.
      # @return [Hash] the parsed deletion result.
      def delete_document(document_id)
        @transport.request(:delete, "/v1/rag/documents/#{document_id}")
      end
    end
  end
end
