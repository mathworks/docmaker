# Math support :1234:

DocMaker extends Markdown with support for mathematical expressions.

## MathMode

The `MathMode` option in `docconvert` and `DocMakerTask` controls whether math syntax is recognized and how recognized math is presented:

| MathMode | Behavior |
| --- | --- |
| `off` (default) | Treats math as ordinary Markdown without math recognition. Math notation can be interpreted as Markdown formatting. |
| `plain` | Recognizes math and displays formula source as visible text without typesetting. Dollar and backtick delimiters remain visible; math fences become `$$` delimiters. |
| `typeset` | Recognizes math and typesets it with KaTeX. Scripts, stylesheets, and fonts are included locally, so typesetting works offline. |

## Math syntax

DocMaker recognizes and protects math before Markdown formatting can alter it. Expressions use LaTeX notation [supported by KaTeX](https://katex.org/docs/supported.html).

*The syntax described below is for cmark-gfm, DocMaker's recommended converter. Supported syntax and behavior vary slightly across [Markdown converters](conversion.md).*

Each example below shows the Markdown input (fenced so it stays literal) followed by its rendered result (built with `MathMode="typeset"`).

### Inline and display math

Use single dollar signs (`$...$`) to delimit inline math.

**Markdown input:**

```markdown
Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle
$\theta = \operatorname{atan2}(y,x)$ fit within the sentence.
```

**Rendered result:**

Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle $\theta = \operatorname{atan2}(y,x)$ fit within the sentence.

Use double dollar signs (`$$...$$`) to delimit display math. The opening and closing delimiters may appear around the expression in a paragraph or on separate lines.

**Markdown input:**

```markdown
The roots of a quadratic equation are
$$
\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
$$
```

**Rendered result:**

The roots of a quadratic equation are

$$
\frac{-b \pm \sqrt{b^2 - 4ac}}{2a}
$$

Inline math cannot have whitespace immediately inside its dollar delimiters, and its closing `$` cannot be followed by a digit. Thus, `$ x$`, `$x $`, and `$x$2` remain literal. These rules also leave prices such as `$20,000 and $30,000` as ordinary text. Escape a literal dollar sign with `\$`, as in `The price is \$5.`

Inline and display expressions may span source lines, but cannot cross blank lines or Markdown container boundaries. A display block with delimiter-only `$$` lines must contain nonblank content and a closing delimiter; otherwise, it is treated as ordinary Markdown.

### Backtick math

Backtick math changes how the converter recognizes math boundaries. A backtick pair inside dollar delimiters protects the expression from an inner `$` closing it. The converter removes that pair before it emits the formula in a structured span.

Ordinary inline math rejects a digit immediately after the closing dollar. Backtick math allows it:

**Markdown input:**

```markdown
Ordinary: $x$2

Backtick: $`x`$2
```

**Rendered result:**

Ordinary: $x$2

Backtick: $`x`$2

Backticks affect the converter's delimiter recognition; they do not change LaTeX escaping. In this second example, `\$` tells KaTeX to typeset a literal currency symbol after the converter has removed the backtick pair.

**Markdown input:**

```markdown
The total is $`\text{price: \$5} + x_i`$.
```

**Rendered result:**

The total is $`\text{price: \$5} + x_i`$.

One enclosing backtick pair is syntax and is removed before typesetting; additional backticks remain formula text. Inline contents must be nonempty. Whitespace and line breaks are preserved, but blank lines and Markdown container boundaries end an expression.

### Fenced math blocks

A fenced block labeled `math` is display math:

**Markdown input:**

````text
```math
\begin{aligned}
a &= b + c \\
d &= e + f
\end{aligned}
```
````

**Rendered result:**

$$
\begin{aligned}
a &= b + c \\
d &= e + f
\end{aligned}
$$

Backtick and tilde fences are supported, including fences longer than three characters. Blank lines are allowed inside the block. An unclosed fence extends to the end of its Markdown container.

### Markdown contexts

Math works in headings, paragraphs, lists, blockquotes, link labels, and table cells. This source shows math in a list, a quote, and a table. Ordinary code spans, indented code, and fences with other labels stay code.

**Markdown input:**

```markdown
- A list item containing $x_i + y_j$.
> A quoted result: $a^2 + b^2 = c^2$.
| Topic | Formula |
| --- | --- |
| Sum | $a_i + b_i = c_i$ |
```

**Rendered result:**

- A list item containing $x_i + y_j$.

> A quoted result: $a^2 + b^2 = c^2$.

| Topic | Formula |
| --- | --- |
| Sum | $a_i + b_i = c_i$ |

Inside table cells, escape pipe characters as `\|`. Math source retains its whitespace and line breaks, with line endings normalized to LF. The alternate TeX delimiters `\(...\)` and `\[...\]` are not recognized.

## Converter behavior

### cmark-gfm

DocMaker controls cmark-gfm's math recognition and output through its custom math extension. It can disable math recognition, preserve recognized math as source text, or emit structured spans for typesetting.

With `MathMode="off"`, cmark-gfm disables its math extension, so math-like text is parsed as ordinary Markdown.

With `MathMode="plain"`, cmark-gfm displays recognized math as source text without typesetting. Dollar and backtick delimiters remain visible. Fenced `math` blocks are displayed with `$$` delimiters instead of fences.

With `MathMode="typeset"`, cmark-gfm emits structured `span.math` elements for KaTeX, with `data-math-style="inline"` or `data-math-style="display"`. Math delimiters and Markdown container prefixes are removed. A fenced `math` block places its display span inside a paragraph.

### GitHub Markdown API

The GitHub Markdown API does not recognize math. It parses math notation as ordinary Markdown, which can interpret parts of an expression as formatting.

With `MathMode="off"`, DocMaker sends Markdown unchanged and leaves math notation subject to the API's ordinary Markdown parsing.

With `MathMode="plain"`, DocMaker scans for dollar math, dollar-backtick math, dedicated display blocks, and fenced `math` blocks before conversion. The scanner follows cmark-gfm's math boundary rules and excludes ordinary code, link destinations, and other non-math contexts. DocMaker protects recognized expressions with tokens, then restores their source as visible text. Dollar and backtick delimiters remain intact. Math fences become `$$` delimiters, with fence indentation and Markdown container prefixes removed from the formula. Formula whitespace and line breaks are preserved, with fenced math line endings normalized to LF.

With `MathMode="typeset"`, DocMaker uses the same scan and protection, then restores structured spans for KaTeX with math delimiters and Markdown container prefixes removed. The scanner is tested against cmark-gfm, while the GitHub Markdown API controls the surrounding Markdown and its behavior may differ.

### GitLab Markdown API

The GitLab Markdown API recognizes math automatically and offers no option to disable it. It returns dollar math and display backtick math in `span.js-render-math`, inline backtick math in `code.js-render-math`, and fenced `math` blocks in `pre.js-render-math`, with inline or display style metadata.

GitLab retains outer backticks for display backtick math. Inline backtick math trims surrounding whitespace and changes line breaks to spaces, while cmark-gfm preserves them. GitLab marks escaped prose dollars with `data-escaped-char` and may include metadata such as `data-sourcepos`.

With `MathMode="off"`, DocMaker sends Markdown unchanged and does not typeset the returned math. It converts GitLab's math spans back to dollar-delimited text, but leaves math code and pre wrappers intact.

DocMaker warns about unescaped dollar signs in this mode. The warning checks backslash escaping without parsing Markdown contexts, so dollars in code and URLs can also trigger it. Escape dollar signs, such as `\$5` or `\$a*b*c\$`, where ordinary Markdown behavior is required, and avoid fenced `math` blocks.

With `MathMode="plain"`, DocMaker uses the same scan, protection, and source restoration process as for GitHub. GitLab may recognize math outside the protected ranges; DocMaker converts those math spans back to dollar-delimited text.

With `MathMode="typeset"`, DocMaker relies on GitLab's math recognition without a protection scan. It normalizes GitLab's math wrappers to `span.math` elements for KaTeX and removes retained outer display backticks. DocMaker restores escaped prose dollars as `$`.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
