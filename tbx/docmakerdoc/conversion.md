# Markdown conversion :arrow_right:

DocMaker converts Markdown to HTML using third-party libraries and services.

## cmark-gfm

By default, DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a CommonMark parsing and rendering library and program in C. The converter is bundled with the toolbox, works offline, and runs on all supported MATLAB platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

*cmark-gfm is the default converter, and is strongly recommended. It's faster :rocket: than hosted services, and your content stays local :lock:.*

### MATLAB hyperlinks

The cmark converter preserves MATLAB commands in Markdown links, including
spaces and literal percent sequences. Use angle brackets around destinations
containing spaces:

```markdown
[Open example](<matlab:edit('My Example.mlx')>)
```

Complete raw HTML MATLAB anchors are also supported:

```html
<a href="matlab:edit('My Example.mlx')">Open example</a>
```

Raw anchors must be well-formed XML-compatible HTML. Escape ampersands as
`&amp;` and quotes inside attribute values as `&quot;` or `&apos;`.
Nested label formatting and attributes are preserved. Anchors in code examples
and comments remain literal. Other raw HTML follows cmark's default behavior.
Open the generated page in MATLAB's browser to execute MATLAB hyperlinks.

### Math extension

DocMaker recognizes math via a custom cmark-gfm extension based on the behavior of [`tex_math_dollars`](https://pandoc.org/MANUAL.html#extension-tex_math_dollars). See [Math support](math.md) for supported syntax, output options, and examples.

### Emoji extension

DocMaker recognizes emoji shortcodes via a custom cmark-gfm extension based on the [gemoji](https://github.com/github/gemoji) database. See [Emoji support](emoji.md) for supported syntax and examples.

## GitHub Markdown API

DocMaker also supports [GitHub Markdown API](https://docs.github.com/en/rest/markdown) to convert Markdown to HTML using GitHub's rendering engine.

GitHub rate-limits API requests, and authenticated requests have a higher limit. A GitHub access token with no permissions is sufficient. To provide a token, set `DOCMAKER_GITHUB_TOKEN` as a MATLAB Secret or environment variable.

The API hostname defaults to `api.github.com`. To use an alternative GitHub instance, set `DOCMAKER_GITHUB_HOSTNAME` as a MATLAB Secret or environment variable.

GitHub Markdown API requires network access and sends document contents to GitHub. See the [GitHub API terms of service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#h-api-terms) and [privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) for further information.

### Math support

GitHub Markdown API does not recognize math. DocMaker scans for math before conversion to support `MathMode="plain"` and `MathMode="typeset"`; see [math support](math.md).

### Emoji support

GitHub Markdown API recognizes emoji shortcodes.

## GitLab Markdown API

DocMaker also supports the [GitLab Markdown API](https://docs.gitlab.com/api/markdown/) to convert Markdown to HTML using GitLab's rendering engine.

This API requires authentication. A GitLab access token with `api` scope is sufficient. To provide a token, set `DOCMAKER_GITLAB_TOKEN` as a MATLAB Secret or environment variable.

The API hostname defaults to `gitlab.com`. To use an alternative GitLab instance, set `DOCMAKER_GITLAB_HOSTNAME` as a MATLAB Secret or environment variable.

The GitLab Markdown API requires network access and sends document contents to GitLab. See the [GitLab API terms of use](https://handbook.gitlab.com/handbook/legal/api-terms/) and [privacy statement](https://about.gitlab.com/privacy/) for further information.

### Math support

GitLab Markdown API [recognizes math](https://docs.gitlab.com/user/markdown/#math-equations) automatically, and the API does not provide a way to disable it. See [Math support](math.md) for DocMaker's mode-specific behavior and escaping guidance.

### Emoji support

GitLab Markdown API recognizes emoji shortcodes.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
