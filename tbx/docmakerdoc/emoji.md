# Emoji support :smile:

DocMaker extends Markdown with support for emoji shortcodes.

Use emoji shortcodes such as `:smile:` to include emoji in Markdown text. All three [Markdown converters](conversion.md) recognize emoji shortcodes.

| Markdown | Output |
| --- | --- |
| `:smile:` | :smile: |
| `:heart:` | :heart: |
| `:+1:` | :+1: |
| `\:smile:` | `:smile:` |
| `:not_a_real_emoji:` | `:not_a_real_emoji:` |

Shortcodes are case-sensitive. Unknown shortcodes such as `:not_a_real_emoji:` remain unchanged. To show a recognized shortcode literally, escape its opening colon: `\:smile:` produces the text `:smile:`.

Shortcodes expand in ordinary Markdown text, including headings, lists, blockquotes, link labels, and table cells. They remain literal inside code spans, indented code, and fenced code blocks.

## Converter behavior

Supported aliases and rendered output can differ between converters. The local [cmark-gfm converter](conversion.md#cmark-gfm) uses the bundled [gemoji](https://github.com/github/gemoji) database. GitHub uses its emoji catalogue, and GitLab uses the `tanuki_emoji` gem. The hosted APIs control their own supported aliases and output.

With `Converter="cmark"`, recognized aliases expand automatically to Unicode emoji. Conversion works offline; no emoji images or browser scripts are needed. Appearance depends on the browser and available fonts.

## Interaction with math support

cmark-gfm treats math notation as ordinary Markdown with `MathMode="off"`, so `$:smile:$` expands the shortcode to an emoji between two visible dollar signs. With `MathMode="plain"` or `MathMode="typeset"`, it preserves shortcodes inside recognized [math](math.md) as part of the formula source. For example, `$:smile:$` retains the characters `:smile:`.

GitHub's Markdown API uses its own shortcode boundary rules. `$:smile:$` remains literal, while `$x + :smile: + y$` expands the shortcode to an emoji. With `MathMode="plain"` or `MathMode="typeset"`, DocMaker recognizes math and protects its source before conversion, preserving shortcodes as part of the formula source.

GitLab's Markdown API expands recognized shortcodes inside ordinary dollar and display backtick math. Both `$:smile:$` and `$x + :smile: + y$` expand the shortcode to an emoji. It preserves shortcodes inside inline backtick math and fenced `math` blocks. With `MathMode="plain"`, DocMaker recognizes math and protects its source before conversion, preserving shortcodes as part of the formula source. Otherwise, DocMaker uses GitLab's math output.

## Editor preview

Emoji shortcode rendering in an editor's preview depends on the editor and its configuration. A shortcode may remain literal in the preview even when DocMaker expands it in the generated HTML.

At the time of writing, the MATLAB editor does not expand emoji shortcodes.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
