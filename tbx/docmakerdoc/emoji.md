# Emoji support :smile:

The local [cmark-gfm converter](conversion.md#cmark-gfm) converts recognized `:shortcode:` aliases from the bundled [gemoji](https://github.com/github/gemoji) database to Unicode emoji. This is enabled automatically and works offline; no emoji images or browser scripts are needed. Appearance depends on the browser and available fonts.

| Markdown | Output |
| --- | --- |
| `:smile:` | :smile: |
| `:heart:` | :heart: |
| `:+1:` | :+1: |

Shortcodes are case-sensitive. Unknown shortcodes such as `:not_a_real_emoji:` remain unchanged. To show a recognized shortcode literally, escape its opening colon: `\:smile:` produces the text `:smile:`.

Shortcodes expand in ordinary Markdown text, including headings, lists, blockquotes, link labels, and table cells. They remain literal inside code spans, indented code, and fenced code blocks.

## Interaction with math support

With `MathMode="off"`, the cmark-gfm converter treats math notation as ordinary Markdown, so `$:smile:$` expands the shortcode to an emoji between two visible dollar signs.

With `MathMode="plain"` or `MathMode="typeset"`, the cmark-gfm converter preserves shortcodes inside recognized [math](math.md) as part of the formula source. It does not convert the shortcode to an emoji. For example, `$:smile:$` retains the characters `:smile:`.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
