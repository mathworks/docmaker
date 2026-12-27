# docconvert :arrow_right:

Convert Markdown documents to HTML

## Syntax

`docconvert(md)` converts the Markdown document(s) `md` to HTML.

Multiple documents may also be specified using `docconvert(md1,md2,...)`.

Explicit paths accept `.md` extensions in any case. Wildcards follow the filesystem's case rules, so `docs/**/*.md` can miss `docs/Reference.MD` on a case-sensitive filesystem.

`docconvert(...,"Root",r)` publishes to the root folder `r`, placing stylesheets and scripts in the subfolder `resources`. The root folder must be a common ancestor of the Markdown documents. If not specified, the root folder is the lowest common ancestor.

`docconvert(...,"Theme",t)` sets the theme `t`. `Theme="light"` and `Theme="dark"` select a fixed theme; `Theme="auto"` selects a responsive theme (default). For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.

`docconvert(...,"MathMode",m)` selects how mathematical expressions in Markdown are handled. `MathMode="off"` (default) treats them as ordinary Markdown, `MathMode="plain"` recognizes math and preserves its source as visible text without typesetting, and `MathMode="typeset"` recognizes math and typesets it with KaTeX. Use single dollar signs `$...$` for inline math, and double dollar signs `$$...$$` for display math.

`docconvert(...,"Syntax",sh)` controls syntax highlighting. `Syntax="on"` (default) highlights tagged code fences with a supported grammar. `Syntax="off"` displays plain code.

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
| `sh`:arrow_right: | syntax highlighting (`on`, default, or `off`) | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `css`:arrow_right: | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `js`:arrow_right: | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | :test_tube: |
| :arrow_right:`html` | HTML document(s) created, as absolute path(s) | string(s) | |
| :arrow_right:`res` | resources folder created, as an absolute path | string | |

## Math

The cmark-gfm converter recognizes math natively when `MathMode="plain"` or `MathMode="typeset"`. Markdown emphasis, links, and emoji are not interpreted inside a recognized expression. `MathMode="off"` disables recognition for that conversion.

Inline math uses `$...$`: there must be no whitespace immediately after the opening dollar or immediately before the closing dollar, and the closing dollar must not be followed by a digit. This keeps prices such as `$20,000 and $30,000` as ordinary text. Use `\$` for a literal dollar. The cmark-gfm converter outputs escaped dollars as `$` in both plain and typeset modes.

`typeset` typesets recognized math spans with [KaTeX](https://katex.org/). The scripts, stylesheet, fonts, and license are copied into the output resources folder, so typesetting works offline. KaTeX typesets only recognized expressions; it does not scan ordinary prose for dollar delimiters.

Display math uses `$$...$$` within prose, or `$$` on separate delimiter-only lines. Dedicated display blocks preserve their contents as LaTeX even when lines resemble Markdown headings or lists. They require nonblank content, a closing delimiter, and no blank line inside. Invalid blocks fall back to ordinary Markdown.

Fenced blocks labeled `math` are also display math. Backtick and tilde fences, including fences longer than three characters, follow normal Markdown fence rules. Blank lines are allowed, and an unclosed fence extends to the end of its container. With `MathMode="plain"`, DocMaker displays the formula source with `$$` delimiters instead of fences. Fence indentation and Markdown container prefixes are removed, and line endings are normalized to LF. Ordinary code spans and code blocks remain code.

GitLab-style backtick math uses ``$`...`$`` for inline expressions and ``$$`...`$$`` for display expressions. The enclosing backtick pair protects internal dollar signs, and the inline form permits a digit after its closing delimiter. Inline contents must be nonempty; whitespace-only contents are allowed. Both forms preserve formula whitespace and line breaks, but cannot cross blank lines or Markdown container boundaries. One outer backtick pair is syntax; additional backticks remain formula text. Plain mode preserves the delimiters; typeset mode passes delimiter-free source to KaTeX.

```text
Inline: $x_i + y_j$

$$
\frac{a_i}{b_j} = c
$$
```

Math source retains whitespace and line breaks, with line endings normalized to LF by the cmark-gfm converter. Inside table cells, escape pipe characters as `\|`; the cmark-gfm math extension preserves that backslash as part of the LaTeX source. Backticks inside ordinary dollar math remain literal source unless they form the enclosing backtick pair described above. The `\(...\)` and `\[...\]` delimiters are not recognized.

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

With `Syntax="on"`, pages with tagged code fences load the local highlight.js runtime. Fences use the grammar registered for their tag, including `matlab`, `markdown` (or `md`), `css`, and `python`. Unsupported tags and untagged code blocks stay plain. Highlighting colors follow the page's `Theme`.

### Postprocessing

Generated HTML may be postprocessed in the browser using JavaScript. Postprocessing code may be included by specifying the optional input `Scripts`. Scripts are included at the end of the body in the order specified to ensure that the HTML content is loaded and rendered before the scripts run.

This feature is experimental :test_tube: and may be removed in a future version.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
