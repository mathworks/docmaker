# Math support :1234:

DocMaker can preserve recognized math source or typeset recognized expressions with [KaTeX](https://katex.org/). Recognition depends on the [Markdown converter](conversion.md).

## MathMode

The `MathMode` option in `docconvert` and `DocMakerTask` controls how math is handled:

| MathMode | Behavior |
| --- | --- |
| `off` (default) | Treats math as ordinary Markdown without math recognition. Math notation can be interpreted as Markdown formatting. |
| `plain` | Recognizes math and preserves its source, including the dollar/backtick delimiters, as visible text without typesetting. |
| `typeset` | Recognizes math and typesets it with KaTeX. Scripts, stylesheets, and fonts are included locally, so typesetting works offline. |

For example:

```matlab
docconvert("guide.md", "MathMode", "typeset") 
```

## Syntax

Cmark recognizes math while parsing Markdown, before emphasis, links, or emoji can alter the expression. Expressions use LaTeX notation supported by [KaTeX](https://katex.org/).

### Inline and display math

Each example shows the Markdown input followed by its rendered result. The
input is fenced so it stays literal; the result is live math when the docs are
built with `MathMode="typeset"`.

**Markdown input:**

```markdown
Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle
$\theta = \operatorname{atan2}(y,x)$ fit within the sentence.
```

**Rendered result:**

Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle
$\theta = \operatorname{atan2}(y,x)$ fit within the sentence.

Use double dollars for a centered display expression. They can surround an
expression within a paragraph or appear on separate lines.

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

Inline dollar math must have no whitespace immediately after its opening
dollar or before its closing dollar, and its closing dollar must not be
followed by a digit. Thus `$ x$`, `$x $`, and `$x$2` stay literal. These rules
also keep prices such as `$20,000 and $30,000` as ordinary text. Escape literal
dollars with `\$`, for example `The price is \$5.`

Inline and display expressions can span source lines, but cannot cross blank lines or Markdown container boundaries. A display block with delimiter-only `$$` lines requires nonblank content and a closing delimiter; otherwise it falls back to ordinary Markdown.

### Backtick math

Backtick math changes how DocMaker recognizes math boundaries. The backtick
pair inside the dollar delimiters protects the expression from an inner
`$` closing it. Cmark removes that pair before it emits the formula in a
structured span; KaTeX then applies the usual LaTeX rules to the formula.

Ordinary inline math rejects a digit immediately after the closing dollar.
Backtick math allows it:

**Markdown input:**

```markdown
Ordinary: $x$2

Backtick: $`x`$2
```

**Rendered result:**

Ordinary: $x$2

Backtick: $`x`$2

Backticks affect cmark's delimiter recognition; they do not change LaTeX
escaping. In this second example, `\$` tells KaTeX to typeset a literal
currency symbol after cmark has removed the backtick pair.

**Markdown input:**

```markdown
The total is $`\text{price: \$5} + x_i`$.
```

**Rendered result:**

The total is $`\text{price: \$5} + x_i`$.

One enclosing backtick pair is syntax and is removed before typesetting;
additional backticks remain formula text. Inline contents must be nonempty.
Whitespace and line breaks are preserved, but blank lines and Markdown
container boundaries end an expression.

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
2x+y &= 5 \\
x-y &= 1
\end{aligned}
$$

Backtick and tilde fences are supported, including fences longer than three characters. Blank lines are allowed inside the block. An unclosed fence extends to the end of its Markdown container. In plain mode, the block is emitted as dollar-delimited display source; in typeset mode, KaTeX typesets it as display math.

### Markdown contexts

Math works in headings, paragraphs, lists, blockquotes, link labels, and table
cells. This source shows math in a list, a quote, and a table. Ordinary code
spans, indented code, and fences with other labels stay code.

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

## Native math output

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

DocMaker publishing maps `MathMode="off"` to mode `0`, `MathMode="plain"` to `1`, and `MathMode="typeset"` to mode `3`; see [math options](docconvert.md#math). KaTeX typesets the structured spans using bundled scripts, CSS, and fonts, without scanning ordinary prose dollars or fetching runtime assets from a CDN. Cmark's HTML renderer emits prose dollars directly; no temporary dollar-marker spans or math postprocessing are needed. Structured output previously used mode `2`; direct callers must now select `3`.

### Comparison with GitLab output

Cmark uses the same structured span for dollar math, backtick math, and fenced math. GitLab's API uses different wrappers, as observed in our API checks:

| Construct | Cmark mode `3` | GitLab API |
| --- | --- | --- |
| Inline dollar math | `span.math`, inline style | `span.js-render-math`, inline style |
| Display dollar math | `span.math`, display style | `span.js-render-math`, display style |
| Inline backtick math | `span.math`, inline style | `code.js-render-math`, inline style |
| Display backtick math | `span.math`, display style | `span.js-render-math`, display style; outer backticks retained |
| Fenced `math` block | Paragraph containing `span.math`, display style | `pre.js-render-math`, display style |

Both outputs carry formula text and inline/display information, but their HTML is not interchangeable. Cmark preserves source whitespace and line breaks; GitLab's inline backtick output trims surrounding whitespace and replaces line breaks with spaces. Cmark removes one outer backtick pair from both structured backtick forms. Cmark emits escaped prose dollars as `$` in structured mode or `\$` in escaped mode; GitLab marks them with `data-escaped-char`. GitLab also emits metadata such as `data-sourcepos`. In typeset mode, DocMaker normalizes GitLab's math span, code, and pre wrappers to `span.math`, removes retained outer display backticks, and restores escaped prose dollars as `$`.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
