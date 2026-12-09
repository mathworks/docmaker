# Math support :1234:

DocMaker extends Markdown with support for mathematical expressions.

## MathMode

The `MathMode` option in `docconvert` and `DocMakerTask` controls whether math syntax is recognized and how recognized math is presented:

| MathMode | Behavior |
| --- | --- |
| `off` (default) | Treats math as ordinary Markdown without math recognition. Math notation can be interpreted as Markdown formatting. |
| `plain` | Recognizes math and preserves its source, including the dollar/backtick delimiters, as visible text without typesetting. |
| `typeset` | Recognizes math and typesets it with KaTeX. Scripts, stylesheets, and fonts are included locally, so typesetting works offline. |

## Math syntax

The converter recognizes math while parsing Markdown, *before* emphasis, links, or emoji can alter the expression. Expressions use LaTeX notation [supported by KaTeX](https://katex.org/docs/supported.html).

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

## Converter output

Converters differ in how they recognize math and represent it in HTML. `MathMode` controls how DocMaker handles math with each converter.

### MathMode="off"

Math-like text is handled as ordinary Markdown, so it may be interpreted as Markdown formatting. cmark-gfm disables its math extension, and the GitHub Markdown API does not recognize math.

The GitLab Markdown API recognizes math automatically and offers no option to disable it. DocMaker sends Markdown unchanged and warns if it contains unescaped dollar signs in this mode. Escape dollar signs, such as `\$5` or `\$a*b*c\$`, where ordinary Markdown behavior is required, and avoid fenced `math` blocks. The warning checks backslash escaping without parsing Markdown contexts, so unescaped dollars in code and URLs can also trigger it. GitLab may still recognize math, although DocMaker does not typeset it.

### MathMode="plain"

Plain mode preserves recognized math as visible source text without typesetting. How delimiters are returned depends on the converter. cmark-gfm preserves dollar and backtick delimiters and emits fenced `math` blocks as dollar-delimited display source. For GitHub and GitLab, DocMaker scans for dollar math, dollar-backtick math, dedicated display blocks, and fenced `math` blocks before conversion, protects them with tokens, then restores their exact original source as text. This preserves delimiters, whitespace, and line breaks before the hosted converter can change them. The scanner follows cmark-gfm's math boundary rules and excludes ordinary code, link destinations, and other non-math contexts. GitLab may still recognize math outside the protected ranges; DocMaker converts its math spans back to dollar-delimited text.

### MathMode="typeset"

Typeset mode emits recognized math as structured spans for KaTeX. KaTeX processes only these spans, not dollar signs in ordinary prose. The KaTeX scripts, stylesheet, and fonts are copied locally, so typesetting works offline. cmark-gfm emits `span.math` with `data-math-style="inline"` or `data-math-style="display"`. For GitHub, DocMaker protects the same math forms as in plain mode, then restores structured spans with math delimiters and Markdown container prefixes removed. The scanner is tested against cmark-gfm, but the hosted converter still controls the surrounding Markdown and its behavior may differ. GitLab uses different wrappers, which DocMaker normalizes before typesetting:

| Construct | cmark-gfm output | GitLab API output |
| --- | --- | --- |
| Inline dollar math | `span.math`, inline style | `span.js-render-math`, inline style |
| Display dollar math | `span.math`, display style | `span.js-render-math`, display style |
| Inline backtick math | `span.math`, inline style | `code.js-render-math`, inline style |
| Display backtick math | `span.math`, display style | `span.js-render-math`, display style; outer backticks retained |
| Fenced `math` block | Paragraph containing `span.math`, display style | `pre.js-render-math`, display style |

The cmark-gfm and GitLab HTML outputs differ in wrapper elements and metadata, though both carry math source and inline/display information. GitLab's inline backtick output trims surrounding whitespace and changes line breaks to spaces; cmark-gfm preserves math source whitespace and line breaks. GitLab marks escaped prose dollars with `data-escaped-char` and may include metadata such as `data-sourcepos`. DocMaker normalizes GitLab's math, code, and pre wrappers to `span.math`, removes retained outer display backticks, and restores escaped prose dollars as `$` before KaTeX typesets the spans.

## Direct cmark-gfm output

For direct conversion, `docmaker.cmarkmd2html(md,mathMode)` accepts these numeric modes. Existing scalar logical arguments still work: `false` selects `0`, and `true` selects `1`.

| Mode | Name | Math output | Escaped prose dollars |
| --- | --- | --- | --- |
| `0` | off | Ordinary Markdown; no math recognition | `$` |
| `1` | literal | Preserved math source and delimiters | `$` |
| `2` | escaped | Preserved math source and delimiters for a dollar-scanning consumer | `\$` |
| `3` | structured | Delimiter-free math source in spans | `$` |

```matlab
html = docmaker.cmarkmd2html("Inline: $x_i$", 3);
```

Structured output represents that expression as `<span class="math" data-math-style="inline">x_i</span>`; display expressions use `data-math-style="display"`. Span text preserves the LaTeX source without dollar delimiters or an enclosing backtick pair, with HTML escaping where needed. For example, ``$`x$y`$`` becomes `<span class="math" data-math-style="inline">x$y</span>`. A consumer must interpret structured spans to typeset them. Modes `1` and `2` preserve the original backtick and dollar delimiters; mode `2` is retained for direct callers using a dollar-scanning consumer.

DocMaker publishing maps `MathMode="off"` to mode `0`, `MathMode="plain"` to mode `1`, and `MathMode="typeset"` to mode `3`; see [math options](docconvert.md#math). The cmark-gfm HTML renderer emits prose dollars directly, so it needs no temporary dollar-marker spans or math postprocessing. Structured output previously used mode `2`; direct callers must now select `3`. Escapes inside formulas and ordinary code are preserved in all enabled modes.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
