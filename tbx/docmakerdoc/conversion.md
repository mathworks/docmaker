# Markdown conversion :arrow_right:

DocMaker converts Markdown to HTML locally using bundled cmark-gfm.

## cmark-gfm

DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a CommonMark parsing and rendering library and program in C. The converter is bundled with the toolbox, works offline, and runs on all supported MATLAB platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

### Math extension

DocMaker recognizes math via a custom cmark-gfm extension based on the behavior of [`tex_math_dollars`](https://pandoc.org/MANUAL.html#extension-tex_math_dollars). See [Math support](math.md) for supported syntax, output options, and examples.

### Emoji extension

DocMaker recognizes emoji shortcodes via a custom cmark-gfm extension based on the [gemoji](https://github.com/github/gemoji) database. See [Emoji support](emoji.md) for supported syntax and examples.

## Migrating to version 0.10.0

Version 0.10.0 removes GitHub and GitLab Markdown API conversion and the `Converter` option. All Markdown conversion uses bundled cmark-gfm.

Remove explicit `Converter` arguments from calls to `docconvert`, `docindex`, and `DocMakerTask`, including `Converter="cmark"`. Remove assignments to the `DocMakerTask.Converter` property. Other options, including `MathMode`, remain available.

| Before (0.9.0) | After (0.10.0) |
| --- | --- |
| `docconvert("docs/*.md", "Converter", "cmark", "MathMode", "typeset")` | `docconvert("docs/*.md", "MathMode", "typeset")` |
| `docindex("docs", "Converter", "github")` | `docindex("docs")` |
| `DocMakerTask("docs/*.md", "Converter", "gitlab")` | `DocMakerTask("docs/*.md")` |

Remove obsolete hosted-converter hostname and access-token settings from your environment and MATLAB Secrets if you no longer need them. DocMaker no longer reads those settings or requires API authentication.

Documents previously converted through a hosted API may render differently. Check the generated pages, especially mathematical expressions and emoji, against the [math](math.md) and [emoji](emoji.md) guidance.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
