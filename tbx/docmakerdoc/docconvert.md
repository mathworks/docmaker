# docconvert :arrow_right:

Convert Markdown documents to HTML

## Syntax

`docconvert(md)` converts the Markdown document(s) `md` to HTML.

Multiple documents may also be specified using `docconvert(md1,md2,...)`.

Explicit paths accept `.md` extensions in any case. Wildcards follow the filesystem's case rules, so `docs/**/*.md` can miss `docs/Reference.MD` on a case-sensitive filesystem.

`docconvert(...,"Root",r)` publishes to the root folder `r`, placing stylesheets and scripts in the subfolder `resources`. The root folder must be a common ancestor of the Markdown documents. If not specified, the root folder is the lowest common ancestor.

`docconvert(...,"Theme",t)` sets the theme `t`. `Theme="light"` and `Theme="dark"` select a fixed theme; `Theme="auto"` selects a responsive theme (default). For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.

`docconvert(...,"MathMode",m)` controls how Markdown math is handled. `MathMode="off"` (default) treats math as ordinary Markdown. `MathMode="plain"` displays recognized math as source text, and `MathMode="typeset"` typesets recognized math with KaTeX. See [Math support](math.md) for syntax, options, and examples.

`docconvert(...,"Syntax",sh)` controls syntax highlighting. `Syntax="on"` highlights fenced code according to the language tag (default). `Syntax="off"` displays plain code.

`docconvert(...,"Stylesheets",css)` includes the stylesheet(s) `css`.

`docconvert(...,"Scripts",js)` includes the script(s) `js`. Scripts are included at the end of the body in the order specified to ensure that the HTML content is loaded and rendered before the scripts run. :test_tube:

Stylesheet and script paths can include wildcards. Patterns with no matches contribute no files.

`[html,res] = docconvert(...)` returns the names of the HTML document(s) `html` and the resources folder `res` created.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `md`:arrow_right: | Markdown document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | yes |
| `r`:arrow_right: | root folder, as an absolute or relative path; default is the lowest common ancestor of `md` | string | |
| `t`:arrow_right: | theme: `light`, `dark`, or `auto`; default is `auto` | string(s) | |
| `m`:arrow_right: | math handling: `off`, `plain`, or `typeset`; default is `off` | string | |
| `sh`:arrow_right: | syntax highlighting: `on` or `off`; default is `on` | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `css`:arrow_right: | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `js`:arrow_right: | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | :test_tube: |
| :arrow_right:`html` | HTML document(s) created, as absolute path(s) | string(s) | |
| :arrow_right:`res` | resources folder created, as an absolute path | string | |

## Examples

```matlab
docconvert("mickey/pluto.md") 
```
converts a single Markdown document `mickey/pluto.md` to HTML `mickey/pluto.html`. Note that this path is *relative*.

```matlab
docconvert("C:\daisy\mickey\pluto.md") 
```
also converts a single Markdown document, this time specified using an *absolute* path.

```matlab
docconvert("mickey/*.md") 
```
converts *all* Markdown documents in `mickey` to HTML.

```matlab
docconvert("mickey/**/*.md") 
```
converts all Markdown documents in `mickey` *and its subfolders*.

```matlab
docconvert(["mickey/pluto.md" "mickey/donald.md"]) 
```
converts *multiple* Markdown documents to HTML.

```matlab
docconvert("mickey/goofy/*.md","Root","mickey")
```
sets the root folder to `mickey`, rather than the lowest common ancestor `mickey/goofy` of the Markdown documents.

```matlab
docconvert("mickey/pluto.md","Stylesheets","huey/louie.css") 
```
copies the stylesheet `huey/louie.css` to the `resources` folder and includes a `<link>` in the HTML `<head>`.

```matlab
docconvert("mickey/pluto.md","Scripts","morty/ferdie.js") 
```
copies the script `morty/ferdie.js` to the `resources` folder and includes a `<script>` in the HTML `<body>`. :test_tube:

## Details

### Markdown support

DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a CommonMark parsing and rendering library and program in C. The converter is bundled with the toolbox, works offline, and runs on all supported MATLAB platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

The bundled converter supports GitHub-Flavored Markdown tables, strikethrough, autolinks, and task lists.

From version 0.9.0, support for hosted GitHub and GitLab Markdown converters is discontinued, so their authentication and hostname settings no longer apply.

See [Emoji support](emoji.md) for shortcode examples, [Math support](math.md) for mathematical syntax and options, and [Syntax highlighting](syntax.md) for languages, options, and examples.

### Unclosed code fences

Conversion warns with `docmaker:UnclosedCodeFence` when a fenced code block has no closing fence. This applies to every language, including `math`, and to fences without a language name. The warning identifies the opening line and the matching fence needed to close the block. Closing fences must use the same character, contain at least as many backticks or tildes as the opening fence, and have no language name.

Conversion continues with Markdown's normal behavior: an unclosed fence extends to the end of the document or its enclosing list item or blockquote. Code inside the block is preserved. Close fences explicitly to avoid accidentally including later Markdown in the code passed to `docrun`.

Use `warning("off","docmaker:UnclosedCodeFence")` to suppress this warning when an unclosed fence is intentional, or `warning("error","docmaker:UnclosedCodeFence")` to stop conversion instead.

### Steps

The conversion consists of 7 steps:
1. Read the Markdown document
2. Convert Markdown to an HTML fragment
3. Tidy up the HTML fragment in preparation for XML postprocessing
4. Replace `.md` links in the fragment to `.html` -- Markdown links to Markdown, HTML links to HTML
5. Build an HTML document around the HTML fragment
   * including default stylesheets, specified stylesheets, and specified scripts
   * using the first level-1 heading `# Heading` as the `<html>` `<title>`
6. Copy the specified stylesheets and scripts to the `resources` folder in the root folder
7. Write the document to an HTML document next to the original Markdown document

### Styling

DocMaker seeks to provide pleasant style by default, but you can override the default styles by specifying your own stylesheets.

For example, to make level-2 headings `## Heading` blue, create and specify a stylesheet with:
```css
h2 {
  color: blue;
}
```

Since cascading stylesheets [*cascade*](https://developer.mozilla.org/en-US/docs/Web/CSS/Cascade), later styles override earlier styles.

Default styling follows the HTML structure generated by cmark-gfm.

With `Syntax="on"`, syntax highlighting is applied to fenced code according to the language tag. Code blocks without a language tag stay plain. Colors follow the page `Theme`.

### Postprocessing

Generated HTML may be postprocessed in the browser using JavaScript. Postprocessing code may be included by specifying the optional input `Scripts`. Scripts are included at the end of the body in the order specified to ensure that the HTML content is loaded and rendered before the scripts run.

This feature is experimental :test_tube: and may be removed in a future version.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
