# frozen_string_literal: true

require "jekyll"
require "jekyll-glossary_tooltip/errors"
require "jekyll-glossary_tooltip/options_parser"

module Jekyll
  module GlossaryTooltip
    # Custom liquid tag implementation.
    class Tag < Liquid::Tag
      def initialize(tag_name, args, tokens)
        super
        @opts = OptionsParser.parse(args)
      end

      def render(context)
        entry = lookup_entry(glossary(context), @opts[:term_query])
        display = @opts[:display] || @opts[:term_query]
        html = <<~HTML
          <span class="jekyll-glossary">
            #{display}
            <span class="jekyll-glossary-tooltip"><span class="jekyll-glossary-tooltip-hidden">(</span>#{render_tooltip_definition(entry)}#{render_tooltip_url(entry, context)}<span class="jekyll-glossary-tooltip-hidden">)</span></span>
          </span>
        HTML
        html.gsub("\n", "")
      end

      private

      LOG_TAG = "Glossary Tag:"

      def render_tooltip_definition(entry)
        return entry["definition"] unless @opts[:display]

        "#{entry["term"]}: #{entry["definition"]}"
      end

      def render_tooltip_url(entry, context)
        # The content of the anchor is set from the CSS class jekyll-glossary-source-link,
        # so that the plugin user can customize the text without touching ruby source.
        return "" if entry["url"].nil?

        url = Liquid::Template.parse(entry["url"]).render(context).strip
        "<br><a class=\"jekyll-glossary-source-link\" href=\"#{url}\" target=\"_blank\"></a>"
      end

      def glossary(context)
        name = (@opts[:glossary] || context.registers[:page]&.[]("glossary") || "glossary").to_s
        context.registers[:site].data[name] || raise(Errors::NoGlossaryFile, name)
      end

      def lookup_entry(glossary, term_name)
        entry = read_term_entry_from_config(glossary, term_name)
        raise Errors::MissingTermDefinition, term_name unless entry["definition"]

        entry["url"] = nil unless entry.key?("url")
        entry
      end

      def read_term_entry_from_config(glossary, term_name)
        entries = glossary.select do |entry|
          entry.key?("term") and term_name.casecmp(entry["term"]).zero?
        end

        case entries.length
        when 0
          raise Errors::MissingTermEntry, term_name
        when 1
          entries[0]
        else
          raise Errors::MultipleTermEntries, term_name
        end
      end
    end
  end
end

Liquid::Template.register_tag("glossary", Jekyll::GlossaryTooltip::Tag)
