# Math playground

This page mixes mathematics with ordinary Markdown so that spacing, wrapping,
parsing and rendering can be checked with cmark-gfm across math modes.
Most examples are valid LaTeX. The final sections contain deliberate literal
text and parser-boundary probes.

## Inline math in prose

Lorem ipsum dolor sit amet, consectetur adipiscing elit. Let $x = 3$ and
$y = 4$, so $x^2 + y^2 = 25$. Sed do eiusmod tempor incididunt ut labore et
dolore magna aliqua. The distance $r = \sqrt{x^2 + y^2}$ fits naturally into
the sentence, while $\theta = \mathop{\mathrm{atan2}}\nolimits(y,x)$ describes its angle.

Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut
aliquip ex ea commodo consequat. A sequence $a_1,a_2,\ldots,a_n$ has mean
$\bar{a} = \frac{1}{n}\sum_{i=1}^{n}a_i$ and centered values
$\tilde{a}_i = a_i - \bar{a}$. Duis aute irure dolor in reprehenderit in
voluptate velit esse cillum dolore eu fugiat nulla pariatur.

Short expressions: $a+b$, $a-b$, $ab$, $a/b$, $a^2$, $a_i$, $a_{ij}$,
$a_i^2$, $\sqrt{a}$, and $\sqrt[3]{a}$.

Greek letters: $\alpha$, $\beta$, $\gamma$, $\delta$, $\epsilon$,
$\theta$, $\lambda$, $\mu$, $\pi$, $\sigma$, $\phi$, and $\Omega$.

Relations: $a < b$, $b > a$, $a \leq b$, $a \geq b$, $a \neq b$,
$a \approx b$, $a \equiv b$, and $a \propto b$.

Punctuation: ($x+y$), [$x-y$], "$xy$", $x/y$; $x^2$: and $x_i$.
Adjacent expressions are $x$,$y$ and $u$+$v$. A sentence ends with $z=0$.

This paragraph has only one formula, $e^{i\pi}+1=0$, surrounded by several
lines of prose. Excepteur sint occaecat cupidatat non proident, sunt in
culpa qui officia deserunt mollit anim id est laborum. Integer posuere
erat a ante venenatis dapibus posuere velit aliquet.

## A heading with $a^2+b^2=c^2$

### A smaller heading with $\nabla\cdot\mathbf{u}=0$

Math can appear in headings as well as paragraphs. The heading above also
checks how formula text interacts with generated heading anchors.

**Bold prose with $\mathbf{x}\in\mathbb{R}^n$** and
*emphasized prose with $f'(x)=2x$* surround the expressions.
There is also ~~deleted prose with $x=0$~~ and a formula containing subscripts,
$\dot{m}_{th}+\dot{m}_{out}$, that must retain its underscores.

### Named operators and renderer compatibility

`\operatorname{Var}(X)` declares a named operator and gives it appropriate
mathematical spacing. It is valid LaTeX and works with DocMaker's bundled
KaTeX, but the `\operatorname` examples fail in the observed GitHub website
rendering. GitHub's website math renderer also differs from its Markdown API.

For compatibility, this playground uses `\mathop{\mathrm{Var}}\nolimits(X)`:
$\mathop{\mathrm{Var}}\nolimits(X)$. Here `\mathrm` makes the letters upright,
`\mathop` supplies operator spacing, and `\nolimits` keeps any subscripts or
superscripts beside the operator. The local tests retain `\operatorname` to
verify KaTeX support.

## Display math

A short display expression on one line:

$$E = mc^2$$

A dedicated display block:

$$
\frac{-b\pm\sqrt{b^2-4ac}}{2a}
$$

Display delimiters can also appear within a paragraph: before
$$\sum_{k=1}^{n}k = \frac{n(n+1)}{2}$$ and after the expression.

Lorem ipsum dolor sit amet, consectetur adipiscing elit. Pellentesque
habitant morbi tristique senectus et netus et malesuada fames ac turpis
egestas. The following expression should leave comfortable space between
the paragraphs and the displayed mathematics.

$$
\left(\sum_{i=1}^{n}x_i y_i\right)^2
\leq
\left(\sum_{i=1}^{n}x_i^2\right)
\left(\sum_{i=1}^{n}y_i^2\right)
$$

Vivamus sagittis lacus vel augue laoreet rutrum faucibus dolor auctor.
Maecenas sed diam eget risus varius blandit sit amet non magna.

## Calculus and transforms

Inline derivatives include $\frac{df}{dx}$, $\frac{\partial f}{\partial x}$,
$\frac{d^2f}{dx^2}$, and $\nabla f$.

$$
\frac{d}{dx}\sin x = \cos x,
\qquad
\frac{d}{dx}e^x = e^x,
\qquad
\int_0^1 x^2\,dx = \frac{1}{3}
$$

$$
f(x+h) = f(x) + h f'(x) + \frac{h^2}{2!}f''(x) + O(h^3)
$$

$$
\widehat{f}(\omega)
= \int_{-\infty}^{\infty} f(t)e^{-i\omega t}\,dt
$$

$$
\lim_{n\to\infty}\left(1+\frac{1}{n}\right)^n=e
$$

## Matrices, vectors, and systems

Let $\mathbf{x}=(x_1,x_2,x_3)^T$ and
$\lVert\mathbf{x}\rVert_2=\sqrt{x_1^2+x_2^2+x_3^2}$.

$$
A = \begin{bmatrix}
1 & 2 & 3 \\
4 & 5 & 6 \\
7 & 8 & 9
\end{bmatrix},
\qquad
I = \begin{pmatrix}
1 & 0 \\
0 & 1
\end{pmatrix}
$$

$$
\begin{aligned}
2x+y &= 5 \\
x-y &= 1 \\
x &= 2,\qquad y=1
\end{aligned}
$$

$$
\det\begin{pmatrix}
a & b \\
c & d
\end{pmatrix}=ad-bc,
\qquad
A\mathbf{v}=\lambda\mathbf{v}
$$

The determinant matrix uses separate source lines for its rows so that
GitHub preserves the `\\` row separator. The compact form
`\begin{pmatrix}a&b\\c&d\end{pmatrix}` is valid for local KaTeX and remains
covered by the tests.

## Piecewise functions and sets

$$
f(x)=\begin{cases}
x^2, & x\geq 0, \\
-x, & x<0.
\end{cases}
$$

Sets and logic: $\mathbb{N}\subset\mathbb{Z}\subset\mathbb{Q}\subset\mathbb{R}$,
$A\cup B$, $A\cap B$, $x\in A$, $x\notin B$,
$\forall x\in A$, $\exists y\in B$, and $P\implies Q$.

The set $S=\{x\in\mathbb{R}\mid 0<x<1\}$ contains the points strictly
between zero and one. Absolute values $|x|$ and norms $\|\mathbf{x}\|$
contain pipe characters that should remain part of the formula.

## Probability and statistics

The mean is $\mathbb{E}[X]=\mu$, the variance is
$\mathop{\mathrm{Var}}\nolimits(X)=\sigma^2$, and the standard deviation is $\sigma$.

$$
p(x)=\frac{1}{\sigma\sqrt{2\pi}}
\exp\left(-\frac{(x-\mu)^2}{2\sigma^2}\right)
$$

$$
P(A\mid B)=\frac{P(B\mid A)P(A)}{P(B)}
$$

$$
\widehat{\beta}=(X^T X)^{-1}X^T\mathbf{y},
\qquad
\mathop{\mathrm{MSE}}\nolimits=\frac{1}{n}\sum_{i=1}^{n}(y_i-\widehat{y}_i)^2
$$

Curabitur blandit tempus porttitor. Donec id elit non mi porta gravida at
eget metus. Suppose $X\sim\mathcal{N}(0,1)$ and $Y=X^2$. Then
$\mathbb{E}[Y]=1$, even though $\mathbb{E}[X]=0$. Aenean lacinia bibendum
nulla sed consectetur.

## Physics, units, and text

Inline units: $v=12\,\mathrm{m\,s^{-1}}$, $T=298\,\mathrm{K}$,
$f=50\,\mathrm{Hz}$, and $\eta=92\%$.

$$
F=ma,\qquad pV=nRT,\qquad V=IR
$$

Text inside formulas: $\text{input}_i$, $\text{output}_j$,
$\underbrace{x_1+\cdots+x_n}_{\text{sum of inputs}}$, and
$\text{A \& B}$.

Arrows and accents: $x\to y$, $x\mapsto f(x)$, $\vec{v}$,
$\hat{x}$, $\bar{x}$, $\dot{x}$, and $\ddot{x}$.

## Backtick math

GitLab-style inline backtick math: $`x_i+y_j`$ and
$`\frac{a}{b}+\sqrt{c}`$.

A literal dollar within a formula: $`\text{cost: \$5}`$.

The inline backtick form permits a digit after its closing delimiter:
$`x`$2. Compare the ordinary dollar boundary probe near the end of the page.

Inline backtick math can span a source line break:
$`a_i +
b_j + c_k`$.

Display backtick math on one line:

$$`\int_0^\pi \sin x\,dx=2`$$

Display backtick math across source lines:

$$`\begin{aligned}
a+b &= c \\
a-b &= d
\end{aligned}`$$

## Fenced math

A backtick fence labelled `math`:

```math
\sum_{k=0}^{\infty}\frac{x^k}{k!}=e^x
```

A tilde fence labelled `math`:

~~~math
\prod_{k=1}^{n}k=n!
~~~

A longer fence, with a blank line inside the math source:

````math
\begin{aligned}
\sin^2\theta+\cos^2\theta &= 1 \\

\tan\theta &= \frac{\sin\theta}{\cos\theta}
\end{aligned}
````

## Lists and task lists

- A scalar expression: $x^2+2x+1=(x+1)^2$.
- A vector expression: $\mathbf{a}\cdot\mathbf{b}=\sum_i a_i b_i$.
  - A nested item with $\mathbf{a}\times\mathbf{b}$.
  - Another nested item with $\lVert\mathbf{a}\rVert_2$.
- A final item with ordinary prose before $\alpha+\beta=\gamma$ and after it.

1. Start with $f(x)=x^3$.
2. Differentiate: $f'(x)=3x^2$.
3. Integrate over an interval:

   $$
   \int_0^2 f(x)\,dx=4
   $$

4. Continue with $f(2)=8$ after the display block.

- [x] Check the identity $\sin^2x+\cos^2x=1$.
- [ ] Check the approximation $\sin x\approx x$ near zero.
- [ ] Check a display formula in a task item:

  $$
  \cos x=1-\frac{x^2}{2!}+\frac{x^4}{4!}-\cdots
  $$

## Blockquotes

> Lorem ipsum dolor sit amet, consectetur adipiscing elit. The quoted
> expression $a_i+b_j=c_{ij}$ should remain inline with the prose.
>
> $$
> \int_a^b f'(x)\,dx=f(b)-f(a)
> $$
>
> Quoted text continues after the display formula, with $a<b$.
>
> > A nested quotation contains $\sqrt{2}\notin\mathbb{Q}$.

> - A quoted list item with $x\in\mathbb{R}$.
> - A quoted list item with $y\in\mathbb{C}$.

> ```math
> \begin{pmatrix}0&-1\\1&0\end{pmatrix}^2=-I
> ```

## Tables

| Topic | Formula | Comment |
| --- | --- | --- |
| Arithmetic | $a^2-b^2=(a-b)(a+b)$ | Inline dollar math |
| Calculus | $\frac{d}{dx}\log x=\frac{1}{x}$ | Fraction and derivative |
| Trigonometry | $\sin(2x)=2\sin x\cos x$ | Functions and spacing |
| Probability | $P(A\cap B)=P(A)P(B)$ | Independent events |
| Absolute value | $\lvert x\rvert$ | TeX commands avoid table separators |
| Backtick math | $`x_i+y_j`$ | Backticks inside dollar delimiters |
| Literal code | `$x_i+y_j$` | Must remain a code span |
| Literal price | \$5.00 | Escaped prose dollar |
| Mixed content | **Mean** $\mu$, *spread* $\sigma$ | Markdown around math |

## Links and surrounding Markdown

[The Gaussian $e^{-x^2/2}$](#probability-and-statistics) is a link whose label
contains math. Another label combines [**bold text** and $\sqrt{2}$](#display-math).

Compare normal text, **bold text**, *italic text*, `inline code`, and
$\text{formula text}$ in the same paragraph. Math next to an emoji also
appears here: $\pi\approx3.14159$ :rocket:.

This expression contains characters that also matter to HTML and Markdown:
$\{x\mid a<x<b\}$, followed by $\text{A \& B}$ and
$\text{[brackets]}+\text{*asterisks*}$.

## Escaped dollars and currency

### Escaped dollars: expected to render correctly

In `typeset` mode, the protecting backslashes disappear but the escaped
dollar signs remain visible. The escaped delimiter examples stay ordinary
text, including their underscores; they should not become mathematical
symbols. The reference text in the table is shown as code so it stays
literal while you compare it with the live examples below.

| Source | Expected `typeset` appearance |
| --- | --- |
| `\$5, \$10.50, and \$1,234.56` | Ordinary text: `$5, $10.50, and $1,234.56` |
| `\$not math\$` | Ordinary text: `$not math$` |
| `\$x_i+y_j\$` | Ordinary text: `$x_i+y_j$`, with the underscores visible |
| `$\text{price}=\$5$` | A typeset formula reading price = $5; the dollar is part of the formula |

Escaped prices: \$5, \$10.50, and \$1,234.56. These should display dollar
signs without being interpreted as math delimiters.

Escaped delimiters: \$not math\$ and \$x_i+y_j\$.

An escaped dollar inside valid math is $\text{price}=\$5$.

### Unescaped currency: limitation of unstructured math rendering

The next two lines are regression probes. In `off` and `plain`, their dollar
signs remain visible. In current cmark `typeset` output, the prices also
remain ordinary text, and only the valid `2+2` expression is typeset.

This limitation concerns browser scanning of unstructured, dollar-delimited
text: both MathJax and KaTeX auto-render can mispair these prices. With
cmark's structured HTML and the KaTeX span adapter, the prices remain
ordinary text and only `2+2` in the second example is typeset. Structured
rendering also displays escaped prose dollars without protecting backslashes.
In the earlier unstructured experiment, missing dollar signs, an italic
"and", and a leftover final dollar exposed the incorrect pairing.

Unescaped currency boundary examples: $20,000 and $30,000.

A price followed by a valid expression: $2390985 and $2+2$.

## Ordinary code should stay code

Code spans: `$x_i+y_j$`, `$$x^2$$`, and ``$`x_i`$``.

```text
This is an ordinary text fence, not a math fence.
$x_i+y_j$
$$
\frac{a}{b}
$$
$`x_i`$
\$5
```

```matlab
% Math-looking text stays code: $x_i+y_j$ and $$x^2$$.
formula = "$x_i+y_j$";
price = "\$5";
```

Indented code also stays code:

    $x_i+y_j$
    $$x^2$$
    \$5

## Raw HTML context

The following paragraph uses raw HTML. It helps compare native Markdown
math recognition with a browser renderer scanning dollar delimiters.

<p>Raw HTML contains $x_i+y_j$ and <strong>bold text with $a^2$</strong>.</p>

## Parser-boundary probes

These intentionally test dollar boundaries. The expectations below are for
the local cmark converter and DocMaker's structured KaTeX rendering.
View the page once with `MathMode="plain"` and once with `MathMode="typeset"`.

### Visual verification guide

All five probes are rejected as math by cmark. In `off` and `plain` modes,
they should appear as ordinary text with their dollar signs visible. Native
structured output also leaves them as text, without math spans. The current
KaTeX adapter therefore leaves all five probes literal in `typeset` mode.

In the earlier unstructured experiment, MathJax scanned the dollar delimiters
after conversion. Its
rules accept spaces at the edges of an expression and digits after the
closing dollar. This means the first three probes become math under MathJax
even though cmark leaves them literal.

KaTeX auto-render also typesets the first three probes. KaTeX rendering
structured cmark spans leaves all five probes literal, following cmark's
boundary rules.

| Probe source | Expected `off` / `plain` appearance | Expected `typeset` appearance |
| --- | --- | --- |
| `$ x$` | Visible `$ x$`, including the space after the first dollar | The same literal text; no typeset expression |
| `$x $` | Visible `$x $`, including the space before the last dollar | The same literal text; no typeset expression |
| `$x$2` | Visible `$x$2` | The same literal text; no typeset expression |
| `$x + y.` | Visible `$x + y.` | The same literal text; no typeset expression |
| `x + y$.` | Visible `x + y$.` | The same literal text; no typeset expression |

Code formatting in this table shows the exact characters to look for. The
live probes below should use normal paragraph text in every mode.
An unmatched dollar should stay within its own paragraph; it should not
consume text from the next probe.

For comparison, the valid control $x$ should become an italic mathematical x
in `typeset` mode. The backtick control $`x`$2 should become an italic
mathematical x followed by an ordinary 2. Cmark recognizes both controls as
math, unlike the ordinary-dollar digit probe.

### Live probes

A space after the opening dollar: $ x$.

A space before the closing dollar: $x $.

A digit immediately after ordinary inline math: $x$2.

An unmatched opening dollar at the end of a paragraph: $x + y.

Unmatched closing-looking text: x + y$.

The alternate TeX delimiters `\(x+y\)` and `\[x^2\]` are shown as code here;
the native extension does not recognize them as math delimiters. They
should remain code text in every publishing mode.

### Currency cross-check

In the escaped-dollar section, escaped prices should show literal dollar
signs in every mode. In `typeset` mode, their protecting backslashes have
already been removed by cmark; KaTeX does not scan the prose dollars.

The two unescaped-currency examples deliberately expose a limitation of the
former MathJax delimiter scanner. cmark-gfm treats the prices as ordinary text,
but MathJax pairs the dollar before the first price with the dollar before
the next number. It then tries to typeset the intervening price and the word
"and". That produced incorrect currency formatting with unstructured
rendering; use escaped dollars for actual prices. In the current
price-followed-by-math example, native structured output recognizes only the expression
`2+2` and leaves the price as text.

## A final paragraph

Lorem ipsum dolor sit amet, consectetur adipiscing elit. Nullam quis risus
eget urna mollis ornare vel eu leo. The final inline expression is
$\lim_{x\to0}\frac{\sin x}{x}=1$. Cras mattis consectetur purus sit amet
fermentum. Donec ullamcorper nulla non metus auctor fringilla.

$$
\boxed{\text{End of the math playground}}
$$
