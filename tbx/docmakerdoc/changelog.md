# Release notes

## Version 0.9.0

* Added support for local Markdown conversion using [cmark-gfm](https://github.com/github/cmark-gfm) and [gemoji](https://github.com/github/gemoji)
* Added `MathMode` option to `docconvert` and `DocMakerTask`: options are `off` (treat math as ordinary Markdown, default), `plain` (preserve math without typesetting), or `typeset` (render math); this replaces the former option `Interpreter`.
* Added `Converter` option to `docconvert`, `docindex`, and `DocMakerTask`: options are `cmark` (local, default), `github` (GitHub Markdown API), or `gitlab` (GitLab Markdown API)
* Unified environment variable and MATLAB Secret names for Markdown API settings: `DOCMAKER_GITHUB_HOSTNAME` and `DOCMAKER_GITHUB_TOKEN` for GitHub, `DOCMAKER_GITLAB_HOSTNAME` and `DOCMAKER_GITLAB_TOKEN` for GitLab
* Switched math typesetting to [KaTeX](https://katex.org/); replaces MathJax
* Added documentation on [math](math.md) and [emoji support](emoji.md)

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
