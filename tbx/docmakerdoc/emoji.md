# Emoji support :smile:

DocMaker extends Markdown with support for emoji shortcodes.

## Shortcodes

Write an emoji shortcode as a name between colons, such as `:smile:`. DocMaker recognizes shortcodes through its cmark-gfm extension using the bundled [gemoji database](https://github.com/github/gemoji).

Shortcodes are case-sensitive. Unknown shortcodes such as `:not_a_real_emoji:` stay as written. To display a shortcode literally, escape its opening colon with a backslash.

**Markdown input:**

```markdown
Thanks! :smile: :heart: :+1:

Write \:smile: to show the shortcode as text.
```

**Rendered result:**

Thanks! :smile: :heart: :+1:

Write \:smile: to show the shortcode as text.

Shortcodes expand in ordinary Markdown text, including headings, lists, blockquotes, link labels, and table cells. They remain literal inside code spans, indented code, fenced code blocks, HTML tags, and link destinations. With `MathMode="off"`, `$:smile:$` expands to an emoji between dollar signs. With `MathMode="plain"` or `MathMode="typeset"`, shortcodes inside recognized [math expressions](math.md) stay part of the formula source.

## HTML generation and rendering

A recognized shortcode becomes a Unicode emoji during conversion. For example, `Thanks! :heart:` produces

```html
<p>Thanks! ❤️</p>
```

The browser displays emoji using available fonts. The MATLAB Editor preview shows shortcodes as written.

Conversion works offline using the bundled gemoji data.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
