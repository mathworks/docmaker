# docconvert :arrow_right:

Convert Markdown documents to HTML

## Syntax

`docconvert(md)` converts the Markdown document(s) `md` to HTML. Wildcards and relative paths are permitted. Literal paths must exist. Files must have the extension `.md`.

Multiple documents may also be specified using `docconvert(md1,md2,...)`.

`docconvert(...,"Root",r)` sets the root folder for shared resources. The root must be a common ancestor of the Markdown documents and defaults to their lowest common ancestor.

`docconvert(...,"Theme",t)` sets the theme `t`. `Theme="light"` and `Theme="dark"` select a fixed theme; `Theme="auto"` selects a responsive theme (default). For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.

`docconvert(...,"MathMode",m)` controls math recognition and rendering. See [Math support](math.md) for syntax, options, and examples.

`docconvert(...,"Syntax",sh)` controls code syntax highlighting. See [Syntax highlighting](syntax.md) for syntax, languages, themes, options, and examples.

`docconvert(...,"Stylesheets",css)` links the stylesheet(s) `css` in `<head>`. Files must have the extension `.css`.

`docconvert(...,"Scripts",js)` adds the script(s) `js` at the end of `<body>`. Files must have the extension `.js`. :test_tube:

`[html,res] = docconvert(...)` returns the absolute paths to the generated HTML files and the resources folder. If no Markdown files match, `html` is an empty string array and `res` is `""`.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `md`:arrow_right: | Markdown document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | yes |
| `r`:arrow_right: | root folder, as an absolute or relative path; default is the lowest common ancestor of `md` | string | |
| `t`:arrow_right: | theme: `light`, `dark`, or `auto`; default is `auto` | string | |
| `m`:arrow_right: | math handling: `off`, `plain`, or `typeset`; default is `off` | string | |
| `sh`:arrow_right: | syntax highlighting: `on` or `off`; default is `on` | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `css`:arrow_right: | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `js`:arrow_right: | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) :test_tube: | string(s) | |
| :arrow_right:`html` | HTML document(s) created, as absolute path(s) | string(s) | |
| :arrow_right:`res` | resources folder created, as an absolute path | string | |

## Examples

```matlab
docconvert("mickey/pluto.md") 
```
converts a single Markdown document `mickey/pluto.md` to HTML `mickey/pluto.html`.

```matlab
docconvert("mickey/**/*.md") 
```
converts all Markdown documents in `mickey` *and its subfolders*.

```matlab
docconvert("mickey/goofy/*.md","Root","mickey") 
```
sets the root folder to `mickey`, rather than the lowest common ancestor `mickey/goofy` of the Markdown documents.

```matlab
docconvert("mickey/pluto.md","Stylesheets","huey/louie.css","Scripts","morty/ferdie.js") 
```
copies the stylesheet and script to the `resources` folder, links the stylesheet in `<head>`, and adds the script at the end of `<body>`. :test_tube:

## Markdown support

DocMaker uses [cmark-gfm](https://github.com/github/cmark-gfm) to convert Markdown to HTML. cmark-gfm is GitHub's fork of cmark, a [CommonMark](https://commonmark.org/) parsing and rendering library and program in C. The converter is bundled with the toolbox, works offline, and runs on all supported MATLAB platforms (Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS).

The bundled converter supports GitHub Flavored Markdown tables, strikethrough, autolinks, and task lists.

See

* [Emoji support](emoji.md) for shortcode examples
* [Math support](math.md) for mathematical syntax and options
* [Syntax highlighting](syntax.md) for languages, options, and examples

Support for hosted GitHub and GitLab Markdown converters was removed in version 0.9.0.

### Footnotes

Use GitHub-style footnotes for citations, assumptions, and other notes. Put a reference such as `[^temperature]` in the text and define it elsewhere in the same Markdown file.

```markdown
This calculation assumes constant temperature.[^temperature]

[^temperature]: Valid over the measured range of 20–25 °C.
```

This calculation assumes constant temperature.[^temperature]

[^temperature]: Valid over the measured range of 20–25 °C.

DocMaker numbers notes in order of first reference in the document body, then follows references within those notes. Each reference links to the note at the bottom of the page, and each note links back to its references. Reuse the same label to refer to a note more than once. A reference in a link label appears after the link. Footnote syntax in image alt text stays literal.

## Generated HTML

The first level-1 heading sets the HTML page `<title>`.

`.md` extensions in link paths are replaced with `.html`.

For `matlab` fenced code blocks, `docconvert` generates `<pre><code class="language-matlab">...</code></pre>`.

## Styling and scripts

Default styling follows the HTML structure generated by cmark-gfm and uses styles from GitHub Markdown CSS.

Use `Stylesheets` to override the default styles. For example, the following CSS makes level-2 headings blue.

```css
h2 {
  color: blue;
}
```

Custom stylesheets load *after* the default stylesheets. The [CSS cascade](https://developer.mozilla.org/en-US/docs/Web/CSS/Cascade) determines which rules apply.

Use `Scripts` to postprocess the generated HTML in the browser. Custom scripts run in the order specified, *after* the browser has parsed the page content and run the bundled scripts. This feature is experimental :test_tube: and may be removed in a future version.

## Warnings and errors

An unclosed [fenced code block](https://spec.commonmark.org/0.31.2/#fenced-code-blocks) tagged `matlab` can cause [`docrun`](docrun.md) to execute text not intended as code.

By default, DocMaker *warns* on unclosed code fences, with identifier `docmaker:UnclosedCodeFence`. This warning applies to all fences, whether tagged or not. To *suppress* the warning, use `warning("off","docmaker:UnclosedCodeFence")`. To turn it into an *error*, use `warning("error","docmaker:UnclosedCodeFence")`.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
