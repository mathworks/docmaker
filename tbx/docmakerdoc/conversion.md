# Markdown conversion :arrow_right:

DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a CommonMark parsing and rendering library and program in C. The converter is bundled with the toolbox, works offline, and runs on all supported MATLAB platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

The bundled converter supports GitHub-Flavored Markdown tables, strikethrough, autolinks, and task lists.

From version 0.9.0, support for hosted GitHub and GitLab Markdown converters is discontinued, so their authentication and hostname settings no longer apply.

## Emoji support

DocMaker extends Markdown with support for emoji shortcodes, based on the [gemoji](https://github.com/github/gemoji) database. See [Emoji support](emoji.md) for examples.

## Math support

DocMaker extends Markdown with support for mathematical expressions, based on the [`tex_math_dollars`](https://pandoc.org/MANUAL.html#extension-tex_math_dollars) convention. See [Math support](math.md) for syntax, options, and examples.

## Syntax highlighting

DocMaker adds language-specific syntax highlighting to code blocks. See [Syntax highlighting](syntax.md) for syntax, language support, options, and examples.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
