# Math support :1234:

DocMaker extends Markdown with support for mathematical expressions.

## Options

Use the `MathMode` option to control math recognition and rendering in [`docconvert`](docconvert.md) and [`DocMakerTask`](DocMakerTask.md).

| Value | Behavior |
| --- | --- |
| `off` (default) | Treats math as ordinary Markdown without math recognition. Math notation can be interpreted as Markdown formatting. |
| `plain` | Recognizes math and displays formula source as visible text without typesetting. Dollar and backtick delimiters remain visible, and math fences become `$$` delimiters. |
| `typeset` | Recognizes math and typesets it with KaTeX. |

## Math syntax

DocMaker recognizes math within Markdown based on the [`tex_math_dollars`](https://pandoc.org/MANUAL.html#extension-tex_math_dollars) convention. Expressions use LaTeX notation as [supported by KaTeX](https://katex.org/docs/supported.html). Within an expression, content that would be treated specially in Markdown -- such as emphasis markers, link syntax, and emoji shortcodes -- is instead treated as math source.

*Dollar signs delimit math expressions. Use `\$` to write a literal dollar sign in ordinary text or within a math expression.*

### Inline math

Use single dollar signs (`$...$`) to delimit inline math.

**Markdown input:**

```markdown
Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle
$\theta = \operatorname{atan2}(y,x)$ fit within the sentence.
```

**Rendered result:**

Lorem ipsum dolor sit amet. The distance $r = \sqrt{x^2 + y^2}$ and angle $\theta = \operatorname{atan2}(y,x)$ fit within the sentence.

In `$...$` inline math, whitespace cannot immediately follow the opening `$` or precede the closing `$`, nor can a digit immediately follow the closing `$`. Spaces elsewhere in the expression are fine, such as those around `+` in `$x + 1$`. Prices such as `$20,000 and $30,000` stay as ordinary text.

### Display math

Use double dollar signs (`$$...$$`) to delimit display math. The opening and closing delimiters may appear around the expression in a paragraph or on separate lines. The expression must not contain blank lines.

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

### Backtick math

GitLab-style backtick math uses ``$`...`$`` for inline expressions and ``$$`...`$$`` for display expressions. The enclosing backticks protect dollar signs inside the expression. Before typesetting, DocMaker strips the enclosing pair of backticks, and preserves enclosed backticks, whitespace, and line breaks in the formula source.

Backticks affect the converter's delimiter recognition, but they do not change LaTeX escaping rules. In the example below, `\$` makes both dollar signs visible in the typeset formula.

**Markdown input:**

```markdown
Our share of the bill is $`\$120 \times \frac{2}{3} = \$80`$.
```

**Rendered result:**

Our share of the bill is $`\$120 \times \frac{2}{3} = \$80`$.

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

Backtick and tilde fences are supported, including fences longer than three characters. Blank lines are allowed inside the block. An unclosed fence extends to the end of its Markdown container. DocMaker strips fence indentation and Markdown container prefixes from the formula source.

### Markdown contexts

Math works in headings, paragraphs, lists, blockquotes, link labels, and table cells. Ordinary code spans, indented code, and fences with other labels stay code.

Dollar-delimited math can span consecutive nonblank source lines within the same Markdown container, such as a paragraph, list item, or blockquote.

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

Inside table cells, escape pipe characters as `\|`. The backslash stays in the LaTeX source. Math source retains its whitespace and line breaks, with line endings normalized to LF. The alternate TeX delimiters `\(...\)` and `\[...\]` are not recognized.

## HTML generation and rendering

With `MathMode="typeset"`, an inline expression such as `$...$` produces

```html
<span class="math" data-math-style="inline">...</span>
```

A display expression such as `$$...$$` produces

```html
<span class="math" data-math-style="display">...</span>
```

Each span contains the formula with its math delimiters and Markdown container prefixes removed. A fenced `math` block wraps its display span in a `<p>` element. KaTeX then typesets the expressions in the browser.

With `MathMode="plain"`, DocMaker emits recognized math as literal text in the HTML. Dollar and backtick delimiters remain visible. For example, `Inline: $x+1$.` produces

```html
<p>Inline: $x+1$.</p>
```

A fenced `math` block becomes a paragraph with the formula between `$$` delimiters.

With `MathMode="off"`, DocMaker parses math-like text as ordinary Markdown. This can lead to unexpected results. For example, Markdown treats the asterisks in `$x*y*z$` as emphasis markers.

```html
<p>$x<em>y</em>z$</p>
```

The browser renders this as \$x*y*z\$. Fenced `math` blocks render as code blocks.

Typesetting works offline because DocMaker copies the KaTeX scripts, stylesheet, and fonts to the output `resources` folder.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
