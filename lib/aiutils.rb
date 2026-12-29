# frozen_string_literal: true

require_relative "aiutils/version"
require_relative "aiutils/errors"
require_relative "aiutils/client"

# Ruby client for the AiUtils Developer API — a unified gateway to chat,
# image, embedding, and media generation models from many AI providers.
#
# @example
#   client = AiUtils::Client.new("ak-dev-YOUR_KEY")
#   response = client.chat.create(model: "gpt-4o", messages: [{ role: "user", content: "Hi" }])
#   puts response["choices"][0]["message"]["content"]
module AiUtils
end
