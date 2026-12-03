# Release notes

## Version 0.9.0

* Added support for local Markdown conversion using [cmark-gfm](https://github.com/github/cmark-gfm) and [gemoji](https://github.com/github/gemoji)
* Added `Converter` option to `docconvert`, `docindex`, and `DocMakerTask`: `cmark` (local, default), `github` (GitHub Markdown API), or `gitlab` (GitLab Markdown API)
* GitHub Markdown API settings can be specified using environment variables or MATLAB Secrets: `DOCMAKER_GITHUB_HOSTNAME` for the hostname and `DOCMAKER_GITHUB_TOKEN` for the token
* GitLab Markdown API settings can be specified using environment variables or MATLAB Secrets: `DOCMAKER_GITLAB_HOSTNAME` for the hostname and `DOCMAKER_GITLAB_TOKEN` for the token

## Version 0.8.0

* Added support for LaTeX expressions using [MathJax](https://www.mathjax.org/) via the `Interpreter="latex"` option in `docconvert`
* Added custom build task `DocMakerTask` to encapsulate the standard `docconvert` &rarr; `docrun` &rarr; `docindex` workflow; available from R2025a

## Version 0.7.0

* Added support for [GitLab Markdown API](https://docs.gitlab.com/api/markdown/)
* Added support for private GitHub and GitLab instances
* Updated build automation documentation :page_with_curl:
* Added Markdown conversion documentation :page_with_curl:
* Automated release process on GitHub :infinity:

## Version 0.6.0

* Initial public release on [GitHub](https://github.com/mathworks/docmaker) :tada: :unlock:

## Version 0.2.0

* Initial private release within MathWorks :tada: :lock:

___

:copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
