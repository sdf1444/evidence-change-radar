require "rails_helper"

RSpec.describe Ai::ResourceChunker do
  it "splits long resources into overlapping passages copied from the original text" do
    text = (1..180).map { |index| "Synthetic sentence number #{index}." }.join(" ")

    chunks = described_class.new.call(text)

    expect(chunks.length).to be > 1
    expect(chunks.all? { |chunk| text.include?(chunk) }).to be(true)
    expect(chunks.each_cons(2).all? { |left, right| right.include?(left.chars.last(60).join) }).to be(true)
  end
end
