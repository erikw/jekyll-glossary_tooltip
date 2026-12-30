# frozen_string_literal: true

require "jekyll-glossary_tooltip/options_parser"
require "jekyll-glossary_tooltip/errors"

P = Jekyll::GlossaryTooltip::OptionsParser
E = Jekyll::GlossaryTooltip::Errors

RSpec.describe Jekyll::GlossaryTooltip::OptionsParser do
  context "when providing valid term name" do
    let(:actual) { P.parse("a_term") }
    let(:expected) do
      { term_query: "a_term",
        display: nil }
    end

    it "parsing works" do
      expect(actual).to eq(expected)
    end
  end

  context "when providing valid term name and valid arg" do
    let(:actual) { P.parse("a_term, display: FancyName ") }
    let(:expected) do
      { term_query: "a_term",
        display: "FancyName" }
    end

    it "parsing works" do
      expect(actual).to eq(expected)
    end
  end

  context "when providing no term name query" do
    it "parsing raises error" do
      expect { P.parse("   ") }.to raise_error(E::OptionsNoTermNameInTag)
    end
  end

  it "accepts a glossary name alongside a display name" do
    expect(P.parse("a_term, display: FancyName, glossary: my-terms")).to eq(
      term_query: "a_term", display: "FancyName", glossary: "my-terms"
    )
  end

  it "accepts digit-leading glossary names and trims separator whitespace" do
    expect(P.parse("a_term, glossary: 3d , display: original")).to eq(
      term_query: "a_term", display: "original", glossary: "3d"
    )
  end

  it "rejects a blank glossary name" do
    expect { P.parse("a_term, glossary:   , display: original") }.to raise_error(E::OptionsBadTagArgumentFormat)
  end

  context "when providing valid term name and invalid arg" do
    it "parsing raises error" do
      expect { P.parse("a_term, unknownArg: what") }.to raise_error(E::OptionsUnknownTagArgument)
    end
  end

  context "when providing invalid format" do
    it "parsing raises error" do
      expect { P.parse("a_term, display = FancyName") }.to raise_error(E::OptionsBadTagArgumentFormat)
    end
  end
end
