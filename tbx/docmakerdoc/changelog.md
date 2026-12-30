# Release notes

## Version 0.10.0

* Bundled [highlight.js](https://github.com/highlightjs/highlight.js) for offline syntax highlighting of code blocks
* Added `Syntax` to `docconvert` and `DocMakerTask` to control syntax highlighting
* Added a [complete example](example.md)

## Version 0.9.0

* Bundled [cmark-gfm](https://github.com/github/cmark-gfm) for offline Markdown conversion
* Removed GitHub and GitLab Markdown APIs and their authentication and hostname settings
* Added emoji support using [gemoji](https://github.com/github/gemoji)
* Added `MathMode` to `docconvert` and `DocMakerTask` to control math recognition and typesetting
* Removed `Interpreter` in favor of `MathMode` (`MathMode="typeset"` replaces `Interpreter="latex"`)
* Switched from MathJax to [KaTeX](https://katex.org/) for offline math typesetting
* Added guides for [math](math.md) and [emoji](emoji.md)
* Added `Force="on"` to `docdelete` to delete all HTML files, including orphaned and separately authored files
* Fixed `DocMakerTask` incremental builds and cleanup with an explicit `Root`
* Use file and folder names as stored *on the file system*, unlike `dir` and `fileattrib` :face_exhaling:
* Updated bundled [GitHub Markdown CSS](https://github.com/sindresorhus/github-markdown-css) to 5.9.0

## Version 0.8.0

* Added support for LaTeX expressions using [MathJax](https://www.mathjax.org/) via the `Interpreter="latex"` option in `docconvert`
* Added custom build task `DocMakerTask` to encapsulate the standard `docconvert` &rarr; `docrun` &rarr; `docindex` workflow; available from R2025a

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

[home](index.md) :house: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
