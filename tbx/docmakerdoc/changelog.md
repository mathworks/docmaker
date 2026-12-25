# Release notes

## Version 0.9.0

* Fixed `DocMakerTask` to derive read-only output declarations from the Markdown sources and publishing root, so incremental builds and cleanup use the generated paths. Specify the Markdown source selection when creating the task.
* Markdown conversion now uses bundled [cmark-gfm](https://github.com/github/cmark-gfm) and works offline
* Included emoji support using [gemoji](https://github.com/github/gemoji)
* Removed GitHub and GitLab Markdown API support and their authentication and hostname settings
* Added `MathMode` option to `docconvert` and `DocMakerTask`: `MathMode="off"` treats math as ordinary Markdown (default), `MathMode="plain"` recognizes math and preserves its source as visible text without typesetting, and `MathMode="typeset"` recognizes and typesets math
* Removed `Interpreter` option; use `MathMode` instead
* Switched math typesetting to [KaTeX](https://katex.org/), replacing MathJax
* Added documentation on [math](math.md) and [emoji](emoji.md) support
* Updated bundled [GitHub Markdown CSS](https://github.com/sindresorhus/github-markdown-css) to version 5.9.0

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
