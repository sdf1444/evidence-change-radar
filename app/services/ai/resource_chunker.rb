module Ai
  class ResourceChunker
    MAX_CHARS = 1_000
    OVERLAP_CHARS = 120

    def call(text)
      content = text.to_s
      chunks = []
      start = 0

      while start < content.length
        finish = [ start + MAX_CHARS, content.length ].min
        if finish < content.length
          boundary = content.rindex(/\s/, finish)
          finish = boundary if boundary && boundary > start + (MAX_CHARS / 2)
        end

        chunk = content[start...finish].to_s.strip
        chunks << chunk if chunk.present?
        break if finish >= content.length

        next_start = [ finish - OVERLAP_CHARS, start + 1 ].max
        next_boundary = content.index(/\s/, next_start)
        start = next_boundary && next_boundary < finish ? next_boundary + 1 : next_start
      end

      chunks
    end
  end
end
