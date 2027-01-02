# Release notes

:warning: denotes compatibility considerations. :bug: indicates bug fixes.

## Version 0.10.0

* Bundled [highlight.js](https://github.com/highlightjs/highlight.js) for offline syntax highlighting of code blocks
* Added `Syntax` to `docconvert` and `DocMakerTask` to control syntax highlighting
  * :warning: Set `Syntax="off"` to disable syntax highlighting
* Added GitHub-style [footnotes](docconvert.md) to Markdown conversion
* Updated `docrun` to recognize code blocks and group output
  * :warning: Regenerate older HTML from the original Markdown with `docconvert` before running `docrun`
  * :warning: Update custom CSS or scripts to use `pre > code.language-matlab` for source and `.docmaker-output` for output
* Fixed `docrun` batching at `Level=7` so each MATLAB code block runs in a separate workspace :test_tube: :bug:
* Added a [complete example](example.md) :page_with_curl:

## Version 0.9.0

* Bundled [cmark-gfm](https://github.com/github/cmark-gfm) for offline Markdown conversion
* Removed GitHub and GitLab Markdown APIs and their authentication and hostname settings
  * :warning: Remove converter, hostname, and token settings from your build configuration
* Added emoji support using [gemoji](https://github.com/github/gemoji)
* Added `MathMode` to `docconvert` and `DocMakerTask` to control math recognition and typesetting
* Removed `Interpreter` in favor of `MathMode`
  * :warning: Replace `Interpreter="latex"` with `MathMode="typeset"`
* Switched from MathJax to [KaTeX](https://katex.org/) for offline math typesetting
  * :warning: Check existing formulas against [KaTeX's supported functions](https://katex.org/docs/supported.html)
* Added guides for [math](math.md) and [emoji](emoji.md)
* Added `Force="on"` to `docdelete` to delete all HTML files, including orphaned and separately authored files
* Fixed `DocMakerTask` incremental builds and cleanup with an explicit `Root` :bug:
* Use file and folder names as stored *on the file system*, unlike `dir` and `fileattrib` :face_exhaling:
* Updated bundled [GitHub Markdown CSS](https://github.com/sindresorhus/github-markdown-css) to 5.9.0

## Version 0.8.0

* Added support for LaTeX expressions using [MathJax](https://www.mathjax.org/) via the `Interpreter="latex"` option in `docconvert`
* Added custom build task `DocMakerTask` to encapsulate the standard `docconvert` &rarr; `docrun` &rarr; `docindex` workflow
  * :warning: Requires MATLAB R2025a or later

## Version 0.7.0

* Added support for [GitLab Markdown API](https://docs.gitlab.com/api/markdown/)
* Added support for private GitHub and GitLab instances
* Updated build automation documentation :page_with_curl:
* Added Markdown conversion documentation :page_with_curl:
* Automated release process on GitHub :gear:

## Version 0.6.0

* Initial public release on [GitHub](https://github.com/mathworks/docmaker) :tada: :unlock:

## Version 0.2.0

* Initial private release within MathWorks :tada: :lock:

___

[home](index.md) :house: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
