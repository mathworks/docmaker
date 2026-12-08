# Markdown conversion

## cmark-gfm

DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a CommonMark parsing and rendering library and program in C. Emoji support is included by [gemoji](https://github.com/github/gemoji). The converter is bundled with the toolbox, works offline, and supports all platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

*cmark-gfm is the default converter, and is strongly recommended. It's faster :rocket: than hosted services, and your content stays local :lock:.*

For direct conversion, `docmaker.cmarkmd2html(md,mathMode)` accepts these numeric modes. Existing scalar logical arguments still work: `false` selects `0`, and `true` selects `1`.

| Mode | Name | Math output | Escaped prose dollars |
| --- | --- | --- | --- |
| `0` | off | Ordinary Markdown; no math recognition | `$` |
| `1` | literal | Preserved math source and delimiters | `$` |
| `2` | escaped | Preserved math source and delimiters for a dollar-scanning consumer | `\$` |
| `3` | structured | Delimiter-free formula text in math spans | `$` |

```matlab
html = docmaker.cmarkmd2html("Inline: $x_i$", 3);
```

Structured output represents that expression as `<span class="math" data-math-style="inline">x_i</span>`. Display expressions use `data-math-style="display"`. Span text preserves the LaTeX source without dollar delimiters or an enclosing backtick pair, with HTML escaping where needed. For example, ``$`x$y`$`` becomes `<span class="math" data-math-style="inline">x$y</span>`. A consumer must interpret structured spans to typeset them. Modes `1` and `2` preserve the original backtick/dollar delimiters. Mode `2` is retained for direct callers using a dollar-scanning consumer; DocMaker publishing uses structured output. Escapes inside formulas and ordinary code are preserved in all enabled modes.

DocMaker publishing maps `MathMode="off"` to mode `0`, `"plain"` to `1`, and `"typeset"` to mode `3`; see [math options](docconvert.md#math). KaTeX renders the structured spans using bundled scripts, CSS, and fonts, without scanning ordinary prose dollars or fetching runtime assets from a CDN. The native renderer emits prose dollars directly; no temporary dollar-marker spans or math postprocessing are needed. Structured output previously used mode `2`; direct callers must now select `3`.

Cmark uses the same structured span for dollar math, backtick math, and fenced math. GitLab's API uses different wrappers, as observed in our API checks:

| Construct | Cmark mode `3` | GitLab API |
| --- | --- | --- |
| Inline dollar math | `span.math`, inline style | `span.js-render-math`, inline style |
| Display dollar math | `span.math`, display style | `span.js-render-math`, display style |
| Inline backtick math | `span.math`, inline style | `code.js-render-math`, inline style |
| Display backtick math | `span.math`, display style | `span.js-render-math`, display style; outer backticks retained |
| Fenced `math` block | Paragraph containing `span.math`, display style | `pre.js-render-math`, display style |

Both outputs carry formula text and inline/display information, but their HTML is not interchangeable. Cmark preserves source whitespace and line breaks; GitLab's inline backtick output trims surrounding whitespace and replaces line breaks with spaces. Cmark removes one outer backtick pair from both structured backtick forms. Cmark emits escaped prose dollars as `$` in structured mode or `\$` in escaped mode; GitLab marks them with `data-escaped-char`. GitLab also emits metadata such as `data-sourcepos`. In typeset mode, DocMaker normalizes GitLab's math span, code, and pre wrappers to `span.math`, removes retained outer display backticks, and restores escaped prose dollars as `$`.

## GitHub Markdown API

DocMaker also supports [GitHub Markdown API](https://docs.github.com/en/rest/markdown) to convert Markdown to HTML using GitHub's rendering engine.

GitHub rate-limits API requests, and authenticated requests have a higher limit. A GitHub access token with no permissions is sufficient. To provide a token, set `DOCMAKER_GITHUB_TOKEN` as a MATLAB Secret or environment variable.

The API hostname defaults to `api.github.com`. To use an alternative GitHub instance, set `DOCMAKER_GITHUB_HOSTNAME` as a MATLAB Secret or environment variable.

GitHub Markdown API requires network access and sends document contents to GitHub. See the [GitHub API terms of service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#h-api-terms) and [privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) for further information.

## GitLab Markdown API

DocMaker also supports the [GitLab Markdown API](https://docs.gitlab.com/api/markdown/) to convert Markdown to HTML using GitLab's rendering engine.

This API requires authentication. A GitLab access token with `api` scope is sufficient. To provide a token, set `DOCMAKER_GITLAB_TOKEN` as a MATLAB Secret or environment variable.

The API hostname defaults to `gitlab.com`. To use an alternative GitLab instance, set `DOCMAKER_GITLAB_HOSTNAME` as a MATLAB Secret or environment variable.

The GitLab Markdown API requires network access and sends document contents to GitLab. See the [GitLab API terms of use](https://handbook.gitlab.com/handbook/legal/api-terms/) and [privacy statement](https://about.gitlab.com/privacy/) for further information.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](DocMakerTask.md) :factory: | [workspace](workspace.md) :construction_worker: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
