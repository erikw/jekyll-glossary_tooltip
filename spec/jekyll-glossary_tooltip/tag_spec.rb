# frozen_string_literal: true

require "fileutils"

require "jekyll-glossary_tooltip/tag"
require "jekyll-glossary_tooltip/errors"

E = Jekyll::GlossaryTooltip::Errors # Make namespace referencing easier here.

RSpec.describe Jekyll::GlossaryTooltip::Tag do
  after(:context) { remove_dest_dir }

  context "when a site is correctly configured" do
    before(:context) do
      site = make_site({ "source" => source_dir("normal") })
      site.process
    end

    let(:page1) { File.read(dest_dir("page1.html")) }
    let(:page2) { File.read(dest_dir("page2.html")) }
    let(:page3) { File.read(dest_dir("page3.html")) }
    let(:page4) { File.read(dest_dir("page4.html")) }
    let(:page5) { File.read(dest_dir("page5.html")) }
    let(:page6) { File.read(dest_dir("page6.html")) }
    let(:page7) { File.read(dest_dir("page7.html")) }
    let(:page8) { File.read(dest_dir("page8.html")) }
    let(:page9) { File.read(dest_dir("page9.html")) }

    it "renders a glossary tag with a URL" do
      expect_tag_match(page1, "term_with_url")
    end

    it "renders a glossary tag without a URL" do
      expect_tag_match(page2, "term_without_url", url: false)
    end

    it "renders a glossary tag from case insensitive lookup" do
      expect_tag_match(page3, "TERM_CASE_INSENSITIVE", term_display: "TerM_Case_Insensitive")
    end

    it "renders a glossary tag having spaces" do
      expect_tag_match(page4, "term with spaces", url: false)
    end

    it "renders a glossary tag with alternative display name" do
      expect_tag_match(page5, "term_with_url", term_display: "term alt display name", tooltip_prefix: "term_with_url: ")
    end

    it "renders a glossary tag with URL rendered from embedded liquid tags" do
      expect_tag_match(page6, "term_with_url_embedded_liquid", href: "/page2.html")
    end

    it "renders no unnecessary space after tooltip" do
      # expect_tag_match(page7, "term_with_url", href: "/page2.html")
      term_name = "term_without_url"
      regex = %r{#{R1}#{term_name}#{R2}#{R_PAR_OPEN}#{term_name} definition}
      regex = Regexp.new(regex.source + %r{#{R_PAR_CLOSE}#{R5}, no space before comma.}.source)

      expect(page7).to match(regex)
    end

    it "renders a glossary tag with Unicode characters in display" do
      # verify that the parser accepts ‘display’ with accents/Unicode
      expect_tag_match(page8, "term_with_url", term_display: "José Álvarez", tooltip_prefix: "term_with_url: ")
    end

    it "uses the page glossary before and after a tag override" do
      expect(page9.scan("An alternate definition").length).to eq(2)
    end

    it "combines a tag's glossary override with a display name" do
      expect_tag_match(page9, "term_with_url", term_display: "original", tooltip_prefix: "term_with_url: ")
    end
  end

  context "when selecting a glossary by name" do
    let(:site) { make_site({ "source" => source_dir("normal") }).tap(&:read) }

    it "uses the selected file without page front matter" do
      tag = Liquid::Template.parse("{% glossary term_with_url, glossary: alternate %}")
      expect(tag.render!({}, registers: { site: site })).to include('href="https://example.org/alternate"')
    end

    it "normalizes a numeric page glossary key" do
      site.data["123"] = site.data.fetch("alternate")
      tag = Liquid::Template.parse("{% glossary term_with_url %}")
      context = { site: site, page: { "glossary" => 123 } }
      expect(tag.render!({}, registers: context)).to include("An alternate definition")
    end

    it "looks up a digit-leading glossary key" do
      site.data["3d"] = site.data.fetch("alternate")
      tag = Liquid::Template.parse("{% glossary term_with_url, glossary: 3d %}")
      expect(tag.render!({}, registers: { site: site })).to include("An alternate definition")
    end

    it "ignores space between the selected glossary and the next comma" do
      tag = Liquid::Template.parse("{% glossary term_with_url, glossary: alternate , display: original %}")
      expect(tag.render!({}, registers: { site: site })).to include("An alternate definition")
    end

    it "reports the missing glossary by name" do
      tag = Liquid::Template.parse("{% glossary term_with_url, glossary: missing %}")
      expect { tag.render!({}, registers: { site: site }) }.to raise_error(E::NoGlossaryFile, /data\.missing/)
    end

    it "does not use a term from the default file when absent from the selected glossary" do
      tag = Liquid::Template.parse("{% glossary term_without_url, glossary: alternate %}")
      expect { tag.render!({}, registers: { site: site }) }.to raise_error(E::MissingTermEntry)
    end
  end

  context "when a site is incorrectly configured (missing term definition)" do
    let(:site) { make_site({ "source" => source_dir("missing_definition") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::MissingTermDefinition)
    end
  end

  context "when a site is incorrectly configured (empty term definition)" do
    let(:site) { make_site({ "source" => source_dir("empty_definition") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::MissingTermDefinition)
    end
  end

  context "when a site is incorrectly configured (missing glossary file)" do
    let(:site) { make_site({ "source" => source_dir("missing_glossary") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::NoGlossaryFile)
    end
  end

  context "when a site is incorrectly configured (missing term in glossary)" do
    let(:site) { make_site({ "source" => source_dir("missing_term") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::MissingTermEntry)
    end
  end

  context "when a site is incorrectly configured (duplicate term in glossary)" do
    let(:site) { make_site({ "source" => source_dir("duplicate_term") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::MultipleTermEntries)
    end
  end

  context "when a site is incorrectly configured (missing term arg in the tag)" do
    let(:site) { make_site({ "source" => source_dir("missing_tag_arg") }) }

    it "building the site will raise an error" do
      expect { site.process }.to raise_error(E::OptionsNoTermNameInTag)
    end
  end
end
