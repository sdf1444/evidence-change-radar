module Ai
  class Adapter
    def self.resolve
      return DeterministicAdapter.new if Rails.env.test?

      adapter_name = ENV.fetch("AI_ADAPTER", Rails.env.development? ? "deterministic" : "")
      case adapter_name
      when "deterministic"
        DeterministicAdapter.new
      when "openai"
        OpenAiAdapter.new
      else
        raise OpenAiAdapter::PermanentError, "Set AI_ADAPTER to either deterministic or openai"
      end
    end
  end
end
