# Math handling by converter

## GitLab off-mode policy (December 2026)

`gitlabpre` now leaves Markdown unchanged in every mode. In `MathMode="off"`, it issues one `docmaker:gitlabpre:MathRecognitionEnabled` warning per call if any dollar has an even number of immediately preceding backslashes, including zero. Detection is lexical, so unescaped dollars in code and URLs can trigger the warning too. Escaped-only input, dollar-free input, and the other modes do not trigger it.

GitLab's Markdown API recognizes math automatically and provides no switch to disable it. Users needing ordinary Markdown behavior should escape dollar signs, for example `\$5` or `\$a*b*c\$`, and avoid fenced `math` blocks. DocMaker does not typeset math in off mode, but cannot undo all effects of GitLab's recognition. Fenced-math detection is not part of the warning.

Dollar masking and placeholder restoration have been removed. Preprocessing returns an empty state struct for the existing hosted-converter interface. Native escaped-dollar spans are still unwrapped, and unrelated image, code, and math postprocessing is retained. Source positions are no longer changed by marker substitution. The older sections below include historical implementation snapshots; the dollar-marker probes record the alternatives investigated before adopting this policy.

## KaTeX publishing integration

`MathMode="typeset"` now uses structured KaTeX rendering for cmark, GitHub,
and GitLab. This makes the successful structured demo experiment part of
normal publishing: `docconvert("demo/math.md", "MathMode", "typeset")` needs
no manual HTML edits. The public modes remain off, plain, and typeset.

Cmark selects native mode 3. GitHub keeps its token preprocessing and the
existing token-to-source map; plain mode restores the delimited text, while
typeset mode splits text nodes around tokens and inserts delimiter-free
inline/display math spans. Attributes and comments receive original text,
not elements. GitHub MATLAB code blocks already follow GitHub CSS conventions
and are left alone. Recognition remains best-effort, with the same syntax
and Markdown-context gaps as before.

GitLab already supplies structured math. In typeset mode, its recognized
span/code/pre wrappers are normalized to `span.math`, with the original math
style and source. One retained outer display backtick pair is removed.
Escaped prose dollars become `$` because the renderer does not scan them.
Existing GitLab off/plain behavior and unrelated image/code normalization
remain; this renderer change does not fix their separate conversion issues.

The shared `katex-render.js` adapter calls KaTeX only for structured spans.
Publishing copies `katex.min.js`, `katex-render.js`, `katex.min.css`,
`katex.rights`, and the supplied fonts into local resources, preserving the
fonts subdirectory and relative paths for nested pages. It uses HTML plus
MathML output and renders formula errors visibly instead of throwing.
MathJax's bundle/configuration/rights and KaTeX auto-render are removed.

The reason for structured rendering is to recognize math once. A browser
scanner can override parser boundaries and pair currency dollars as math;
direct span rendering avoids that second scan. Bundled fonts also eliminate
MathJax's cold-cache dependency on CDN font assets. Formula support follows
KaTeX rather than MathJax, including its limitations on cross-references and
automatic numbering. Off/plain modes do not add renderer assets.

Verification passed all 257 converter and publishing tests in the working
tree. An isolated commit snapshot excluding the separate GitLab off-mode
masking work passed all 254 applicable tests. Hosted
postprocessing is covered with response fixtures; no live hosted API call
was needed for these checks. Normal publishing regenerated the main demo
and its nested browser-check page. Fresh Chrome sessions with network
requests blocked rendered all 161 main-page formulas and both nested-page
equations, with local fonts and no JavaScript, formula, or font errors.
Currency and boundary probes remained literal. A separate malformed-formula
probe displayed its error without preventing the following valid formula
from rendering. The MATLAB project file list now includes the KaTeX assets
and fonts and no longer references the removed MathJax files.

The following sections record the manual experiments that led to this
integration, followed by the current native summary and earlier research.

### KaTeX security settings

The bundled renderer reports KaTeX 0.19.1. The [published
advisories](https://github.com/KaTeX/KaTeX/security/advisories) put the
prototype-pollution trust bypass (CVE-2026-103923) in versions from 0.11.0
up to, but excluding, the patched 0.18.2 release. The `\htmlData` issue
(CVE-2025-23207) was patched in 0.16.21; URL protocol normalization and the
`\edef`/Unicode macro-expansion limit issues were patched in 0.16.10.
The bundled version is newer than these fixes.

The adapter explicitly sets `trust: false`, `maxExpand: 1000`, and
`maxSize: 20`. Trusted commands that create links, load images, or set HTML
attributes remain disabled. Macro expansion is limited to 1000 expansions
per expression. Explicit TeX dimensions, such as those in `\rule` and
`\hspace`, are capped at 20 em, relative to the math font size. This is not
a cap on an equation's total width or height; a large matrix can exceed it.
The trust and expansion settings make the existing defaults explicit; the
dimension limit adds a bound that was previously unlimited.

Source is read through `textContent`, and `katex.render` constructs the DOM.
The adapter does not inject rendered HTML strings or raw exception messages.
It retains HTML plus MathML output and visible formula errors. These settings
do not sanitize arbitrary HTML elsewhere in a Markdown document. This setup
assumes project-authored documentation; accepting untrusted Markdown would
require considering sanitization of the whole document, with support for
KaTeX's SVG and MathML output. See the [KaTeX security
guidance](https://katex.org/docs/security).

Fresh offline Chrome probes through the actual adapter confirmed that links,
mixed-case JavaScript URLs, images, and HTML data/class commands remained
disabled even with a writable inherited `trust: true` value. A recursive
macro produced an expansion-limit error, and a 100 em rule rendered at
20 em in both dimensions. A malformed formula displayed its error and the
following valid expression still rendered. All 161 demo formulas rendered
with local fonts and no JavaScript or font errors.

## Manual KaTeX demo experiment

`demo/math.html` was first manually switched from MathJax to KaTeX to try
rendering the existing unstructured, dollar-delimited math. The structured
follow-up below records the second manual experiment. Neither experiment changes the
parser, DocMaker publishing options, or resource-copying code. Regenerating
the demo overwrites the manual HTML changes.

The setup was:

1. Copy `katex.min.js`, `auto-render.min.js`, `katex.min.css`, `katex.rights`,
   and the complete `fonts` directory from `tbx/docmaker/resources` into
   `demo/resources`. Keep `fonts` beside the stylesheet so its relative font
   URLs resolve. The supplied fonts are WOFF2 files.
2. Add the local stylesheet inside the HTML head:

   ```html
   <link rel="stylesheet" href="resources/katex.min.css">
   ```

3. Replace the `mathjax-config.js` and `tex-mml-chtml.js` script elements at
   the end of the body with:

   ```html
   <script src="resources/katex.min.js"></script>
   <script src="resources/auto-render.min.js"></script>
   <script>
   renderMathInElement(document.querySelector('main'), {
       delimiters: [
           {left: '$$`', right: '`$$', display: true},
           {left: '$`',  right: '`$',  display: false},
           {left: '$$',  right: '$$', display: true},
           {left: '$',   right: '$',  display: false}
       ],
       throwOnError: false
   });
   </script>
   ```

KaTeX itself renders a supplied TeX expression; the separate auto-render
script finds delimiters in page text and calls KaTeX. Longer and backtick
delimiters precede ordinary inline dollars in the configuration. The default
auto-render exclusions leave `pre` and `code` elements untouched. The default
rendered output includes HTML and MathML. Structured math spans would instead
use a small adapter that passes each span's text and display style directly
to KaTeX, without auto-render scanning.

The supplied KaTeX reports version 0.19.1. A fresh Chrome session with network
requests blocked rendered 139 inline and 26 display formulas, loaded local
fonts, and reported no formula or JavaScript errors. No math was rendered
inside code blocks. A screenshot check showed the existing styles working
with inline, heading, and display formulas.

The demo still exposes delimiter-scanning differences: escaped prose dollars
remain literal with visible protecting backslashes, whereas MathJax removes
those backslashes. An escaped dollar inside a formula renders correctly.
Unescaped currency can still be paired as math, and the space and
closing-before-digit boundary probes are typeset independently of cmark's
recognition rules. Unmatched dollars remain literal. This experiment does
not add escape cleanup or change those boundary rules.

### Structured KaTeX follow-up

Structured cmark output worked well with KaTeX. The same local KaTeX script,
stylesheet, rights file, and fonts were reused; `auto-render.min.js` was no
longer loaded. Only the generated demo HTML was changed.

To generate the structured content, call the MEX directly with mode `3`,
then retain the usual HTML-to-XML conversion and code-block postprocessing:

```matlab
md = string(fileread('demo/math.md'));
html = string(docmaker.cmarkmd2html(md, 3));
doc = docmaker.html2xml(html);
docmaker.cmarkpost(doc);
docmaker.replacelinks(doc, '.md', '.html');
```

Serialize the resulting document with `matlab.io.xml.dom.DOMWriter`, without
an XML declaration, and replace the contents of the demo's `main` element
with that fragment. Preserve the existing page head, stylesheets, and body
wrapper. This bypasses `md2xml`'s public MathMode mapping, which currently
does not expose structured output.

The fragment contains spans such as
`<span class="math" data-math-style="inline">x_i</span>`, with TeX source
instead of dollar delimiters. Replace the auto-render script and delimiter
configuration with this adapter at the end of the body:

```html
<script src="resources/katex.min.js"></script>
<script>
document.querySelectorAll('main .math[data-math-style]').forEach(element => {
    katex.render(element.textContent, element, {
        displayMode: element.dataset.mathStyle === 'display',
        throwOnError: false,
        output: 'htmlAndMathml'
    });
});
</script>
```

A fresh Chrome session with network requests blocked rendered all 161 math
spans: 135 inline and 26 display formulas, with no formula or JavaScript
errors. Local fonts loaded, code blocks remained untouched, and the visual
layout looked good.

Escaped prose dollars now display without backslashes. Unescaped currency
remains ordinary text; in `$2390985 and $2+2$`, only `2+2` renders as math.
All five invalid boundary probes remain literal. Cmark decides which source
is math once, and the adapter renders only those spans, avoiding the second
delimiter scan that caused the unstructured rendering limitations. The
parser and publishing code required no changes; regenerating through the
ordinary publishing path still overwrites this manual setup.

## Implemented native local math

The local cmark-gfm converter uses the project-owned C extension in
`src/math.c`; the upstream submodule remains unmodified. Recognition and
rendering are selected per conversion, with no persistent runtime switch:

```matlab
html = docmaker.cmarkmd2html(markdown, 0); % Off: ordinary Markdown
html = docmaker.cmarkmd2html(markdown, 1); % Literal math and dollars
html = docmaker.cmarkmd2html(markdown, 2); % Math with escaped prose dollars
html = docmaker.cmarkmd2html(markdown, 3); % Structured math spans
```

The optional mode must be a real numeric scalar equal to 0, 1, 2, or 3.
Scalar logicals remain supported: false means 0 and true means 1. Publishing
maps `MathMode="off"` to 0, `"plain"` to 1, and `"typeset"` to 3. Escaped mode
2 remains available to direct callers using dollar-scanning consumers; the
bundled renderer no longer needs it.

Supported forms are ordinary inline/display dollar math, dedicated display
blocks with delimiter-only dollar lines, GitLab-style inline/display
backtick math, and fenced blocks whose first info-string word is `math`.
Inline dollar boundaries follow the Pandoc rules recorded below. Backtick
math protects internal dollars and allows a following digit. One enclosing
backtick pair is syntax and is removed from structured output. Ordinary code
is excluded; math in link labels and table cells is supported. Native TeX
`\(...\)` and `\[...\]` delimiters remain unsupported.

Math is consumed before Markdown can alter its contents. Structured output
uses `span.math` with `data-math-style="inline"` or `"display"`, containing
HTML-escaped, delimiter-free TeX source. The native renderer emits escaped
prose dollars as `$` in literal and structured modes and as `\$` in escaped
mode. There are no temporary escaped-dollar marker spans. `cmarkpost` only
normalizes MATLAB code blocks.

C callers attach the extension with `cmark_gfm_math_attach(parser)` before
feeding a fresh parser, and choose rendering flags per call. Existing native
parsing and rendering tests continue to cover all four modes.

## Earlier converter investigation

The remainder records behavior and design notes from before the native extension. References below to the "current" cmark tokenizer or proposed local syntax describe that earlier baseline; the implementation summary above supersedes them for local cmark conversion.

These examples use the same Markdown with local cmark, GitHub's Markdown API, and GitLab's Markdown API. **Converter output** means the HTML returned by cmark or the hosted API, before DocMaker parses or changes it. Unless noted otherwise, the raw-output examples show converters receiving the Markdown exactly as shown. In this historical implementation snapshot, cmark and GitHub preprocessors tokenize recognized dollar-delimited math in `plain` and `typeset` modes; in `off` mode they leave Markdown unchanged. GitLab preprocessing now leaves Markdown unchanged in every mode and warns about unescaped dollars in `off` mode. GitLab postprocessing handles escaped-dollar and math spans returned by its API. Snippets omit GitLab metadata such as `data-sourcepos` when it does not affect the behavior shown.

## Simple inline math

Input:

```markdown
Inline: $x_i + y_j$
```

**Raw converter output, before DocMaker processing:** cmark and GitHub keep the delimiters as ordinary HTML text:

```html
<p>Inline: $x_i + y_j$</p>
```

GitLab's raw API response recognizes the expression and returns a span without delimiters:

```html
<p>Inline: <span class="js-render-math" data-math-style="inline">x_i + y_j</span></p>
```

**Current DocMaker postprocessing with `MathMode="typeset"`:** the cmark and GitHub text remains dollar-delimited. DocMaker replaces GitLab's math span with dollar-delimited text. The final HTML therefore gives MathJax `$x_i + y_j$` for all three.

DocMaker output (current):

```html
<p>Inline: $x_i + y_j$</p>
```

## Display math

Input:

```markdown
Display math:

$$
\frac{a_i}{b_j} = c
$$
```

**Raw converter output, before DocMaker processing:** cmark and GitHub retain the two dollar delimiters, including the newlines:

```html
<p>$$
\frac{a_i}{b_j} = c
$$</p>
```

GitLab's raw API response returns a display-style math span; the delimiters are absent:

```html
<p><span class="js-render-math" data-math-style="display">
\frac{a_i}{b_j} = c
</span></p>
```

**Current DocMaker postprocessing with `MathMode="typeset"`:** cmark and GitHub keep their delimiters. DocMaker replaces GitLab's span with text bounded by `$$`, retaining the expression and line breaks for MathJax.

DocMaker output (current):

```html
<p>$$
\frac{a_i}{b_j} = c
$$</p>
```

## Underscores that Markdown treats as emphasis

Input:

```markdown
Inline: $\dot{m}_{th} + \dot{m}_{out}$
```

**Raw converter output, before DocMaker processing:** cmark and GitHub parse part of the expression as Markdown emphasis:

```html
<p>Inline: $\dot{m}<em>{th} + \dot{m}</em>{out}$</p>
```

GitLab's raw API response recognizes the math first and returns the LaTeX source inside its span:

```html
<p>Inline: <span class="js-render-math" data-math-style="inline">\dot{m}_{th} + \dot{m}_{out}</span></p>
```

**Current DocMaker processing with `MathMode="typeset"`:** cmark and GitHub preprocessors replace the complete equation with a token before conversion, so Markdown cannot turn the subscripts into emphasis. Their postprocessors restore the original source in the XML text node. GitLab recognizes the math directly and DocMaker replaces its math span with dollar-delimited text. The final expression for each converter is:

```html
<p>Inline: $\dot{m}_{th} + \dot{m}_{out}$</p>
```

The same issue occurs in display math: cmark and GitHub can place em tags around Markdown-parsed regions inside the display delimiters. GitLab keeps the subscript source in its display span. DocMaker restores the cmark and GitHub fragments before MathJax runs.

## Currency and literal dollar signs

Literal escaped dollars in prose and code are separate from issue #51's MathJax bundle-loading concern. This section records converter output and DocMaker's handling; the limitation around escaped dollars inside math is described under **Escaped-dollar limitation**.

Input:

```markdown
Cost: $2.00.
Literal delimiters: \$not math\$.
```

**Raw converter output when given the Markdown above directly:** `$2.00` has no closing dollar. cmark and GitHub remove the backslashes from `\$not math\$`:

```html
<p>Cost: $2.00.</p>
<p>Literal delimiters: $not math$.</p>
```

GitLab's raw API response marks each escaped dollar as a character span instead:

```html
<p>Literal delimiters: <span data-escaped-char="">$</span>not math<span data-escaped-char="">$</span>.</p>
```

**Current DocMaker preprocessing with `MathMode="typeset"`:** cmark and GitHub recognize only unescaped dollar-delimited math. These escaped delimiters are not recognized, so the Markdown is sent to the converters unchanged. GitLab preprocessing also leaves the Markdown unchanged in this mode; its API returns escaped dollars in `data-escaped-char` spans. The raw converter output above is the direct-converter baseline.

**Current DocMaker postprocessing with `MathMode="typeset"`:** GitLab unwraps its escaped-dollar spans as `\$`. MathJax's `processEscapes` setting treats those as literal dollars. cmark and GitHub do not separately protect escaped dollar signs outside recognized equations; if their APIs remove the backslashes, MathJax can interpret the resulting pair of dollar signs as an equation. This is a known limitation.

DocMaker output (current):

```html
<p>Cost: $2.00.</p>
<p>Literal delimiters: \$not math\$.</p>
```

## Code spans and fenced code

Input:

````markdown
Code span: `$x_i + y_j$`

```text
$x_i + y_j$
\$not math\$
```
````

**Raw converter output, before DocMaker processing:** all three converters keep math-like text in a code span as code:

```html
<p>Code span: <code>$x_i + y_j$</code></p>
```

They also keep fenced contents inside `<pre><code>`. Their wrappers differ: cmark puts the language on `<code class="language-text">`, GitHub uses `<pre lang="text">`, and GitLab uses a surrounding code-block `<div>` with line spans.

**Current DocMaker preprocessing and postprocessing with `MathMode="typeset"`:** cmark and GitHub skip code spans and code blocks while recognizing math, so their contents are not tokenized. GitLab leaves the Markdown unchanged and unwraps any API-marked escaped-dollar spans afterward. Code and preformatted content remains inside `<code>` or `<pre>`; MathJax skips those elements, so their dollar signs are not treated as math.

## Ordinary Markdown outside math

Input:

```markdown
Outside math: foo_bar and *emphasis*.
```

**Raw converter output, before DocMaker processing:** all three preserve `foo_bar` and parse `*emphasis*` as emphasis. GitLab adds source-position and direction attributes, but the text semantics are the same.

**Current DocMaker postprocessing with `MathMode="typeset"`:** the math cleanup only acts on delimiter-bounded expressions, leaving this ordinary Markdown unchanged.

## GitLab's documented math syntax

[Issue #45](https://github.com/mathworks/docmaker/issues/45) links to [Pandoc's `tex_math_dollars` documentation](https://pandoc.org/MANUAL.html#extension-tex_math_dollars) and [GitLab merge request 94111](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/94111). The MR is merged and says that GitLab's Markdown math filter follows the Pandoc delimiter rules.

The MR's local validation instructions enabled the `markdown_dollar_math` feature flag for a group. That describes the setup at the time of the MR; it does not establish the current flag or deployment status.

### Additional cases suggested by the documentation

The Pandoc rules and the MR's test list suggest these follow-up cases. I replayed them as synthetic Markdown against the current GitLab Markdown API. The table summarizes the documented expectations; current API results follow it. These requests show API parsing and returned HTML, not final browser-side math rendering.

| Case | Markdown example | Documented behavior or expected result |
| --- | --- | --- |
| Inline expression | `before $2+2$ after` | The paired dollar expression is inline math within surrounding prose. |
| Space after opener | `$ 2+2$` | Not math: the opening `$` must be followed immediately by a non-space character. |
| Space before closer | `$2+2 $` | Not math: the closing `$` must be preceded immediately by a non-space character. |
| Digit after a closing candidate | `$x$2` | The `$` before `2` cannot close the expression because it is followed by a digit. |
| Currency-like text | `$20,000 and $30,000` | Not math; the second dollar is followed by a digit. |
| Currency followed by a real expression | `$2390985 and $2+2$` | The first dollar does not close an expression before the digit; the later `$2+2$` is the valid math pair in the MR's test data. |
| Multiple inline expressions | `$22+1$ and $2390985 + a^2$` | Both expressions are recognized independently in the MR's examples. |
| Inline display expressions | `$$2+2$$ and $$22+1$$` | The MR's test data uses `$$...$$` for inline display math, including repeated expressions. |
| Display block | `$$` newline `2+2` newline `$$` | Recognized as block display math. Whitespace around the formula is allowed, but there must be no blank line inside the delimiter pair. |
| Blank line inside display | `$$` newline `2+2` blank line `3+3` newline `$$` | Not one display-math block; the delimiters cannot enclose a blank line. |
| Fenced display math | A fenced block labeled `math` | The MR adds ` ```math ` blocks as block display math. |
| Backtick-delimited formula | ``$`2+2`$`` or ``$$`2+2`$$`` | Included in the MR's inline-math and inline-display test data. |
| Code boundary | `` `$2+2$` `` | Code-span contents should remain code, not math. The MR includes cases where delimiters touch or sit beside code spans. |
| Literal dollar inside math | `and $2+\$2$` | The MR explicitly lists backslash-escaped dollars inside math as unsupported at that time; track this separately from literal escaped dollars in ordinary text. |

### Raw HTML returned by the current GitLab API

- The whitespace and digit boundaries behaved as documented. `$ 2+2$`, `$2+2 $`, `$x$2`, and `$20,000 and $30,000` came back as ordinary paragraph text, without math spans.
- In `$2390985 and $2+2$`, the first dollar remained literal and only `2+2` became an inline math span. Multiple inline formulas and multiple `$$...$$` expressions in one paragraph each became separate spans.
- `$$ 2+2 $$` and a block with whitespace around `2+2` became display spans. A blank line inside the block split the content into paragraphs and did not produce a math span.
- A fenced `math` block was identified as display math, but the API represented it as a `pre.js-render-math` element. The `$`-backtick-`$` inline form became `code.js-render-math`; the `$$`-backtick-`$$` form became a display span whose text still contained the backticks. A regular code span stayed ordinary `code` without math metadata.
- `and $2+\$2$` became a math span containing `2+\$2`. The current API therefore recognizes the outer math expression, but this response alone does not establish whether GitLab's browser renderer successfully renders the escaped dollar. That remains different from the MR's historical report that it did not work.

### Current GitLab postprocessing of math output

This is separate from the API HTML above. The current `gitlabpost` implementation converts `span.js-render-math` elements back to dollar-delimited text. It leaves GitLab's `pre.js-render-math` and `code.js-render-math` wrappers in place; MathJax normally skips `pre` and `code`, so fenced and inline-code math won't follow the same MathJax path as ordinary math spans. The backtick-delimited display span is converted, but its literal backticks are retained.

Backtick-containing math forms were deferred in this historical snapshot. GitLab now receives the source unchanged in every mode; off mode warns about unescaped dollars but does not prevent native backtick math recognition. The historical plain/typeset postprocessing left `code.js-render-math` untouched and retained literal backticks in display math spans. Current typeset normalization is described at the start of this file.

When fenced math is implemented, it must support valid fences longer than three backticks. Include a four-backtick `math` fence with a matching closing fence in future coverage. The current GitLab API probe checked only a three-backtick fence; longer fences remain unverified.

The whitespace, currency, repeated-formula, blank-line, fenced, and backtick cases above have now been probed through the current API. The remaining uncertainty is how GitLab's browser-side math renderer displays escaped dollars inside math; API HTML alone does not answer that.

### Delimiter rules documented by Pandoc and the MR

- Inline math uses `$...$`. The opening dollar must be immediately followed by a non-space character. The closing dollar must be immediately preceded by a non-space character and must not be followed by a digit.
- This avoids interpreting prices such as `$20,000 and $30,000` as an equation: the second dollar is followed by a digit.
- Display math uses `$$...$$`. It can appear inline, or on separate lines as a display block. Block delimiters may have whitespace around the formula, but no blank line may occur between the opening and closing delimiters.
- The MR also adds fenced display math using a `math` code fence:

  ````markdown
  ```math
  a^2 + b^2 = c^2
  ```
  ````

- The MR's test data includes backtick-delimited formula variants such as ``$`2+2`$`` and ``$$`2+2`$$``.

### Escaped-dollar limitation

Pandoc's documentation says to backslash-escape literal dollar signs. However, MR 94111 explicitly says that backslash-escaped `$` inside math did not work in that implementation and points to [GitLab work item 113462870](https://gitlab.com/gitlab-org/gitlab/-/work_items/113462870). So the Pandoc description is the intended syntax, while the merged GitLab change records an implementation gap at that time. Do not assume that a literal dollar inside a GitLab math expression is supported based on the Pandoc rule alone.

In the current implementation, cmark and GitHub tokenize recognized equations before Markdown conversion, but do not separately preserve escaped dollars outside equations. GitLab postprocessing uses the API's `data-escaped-char` spans. None of these paths changes how GitLab parses a literal dollar inside a math expression. The cmark and GitHub paths use Pandoc-style delimiter boundaries and do not implement GitLab's additional syntax.

## Raw converter comparison

- **cmark:** Returns ordinary HTML with dollar delimiters still in text. Markdown emphasis parsing can split LaTeX subscript syntax into `<em>` tags. Escaped dollar backslashes are removed.
- **GitHub:** For these examples, math and escaped-dollar behavior matches cmark. Its fenced-code HTML wrapper differs from cmark's.
- **GitLab:** Converts math to `js-render-math` spans with inline/display metadata and marks escaped dollars with `data-escaped-char`. It already preserves LaTeX subscripts inside math spans. Its code blocks use GitLab-specific wrapper markup.

## Current DocMaker preprocessing and postprocessing

This section records historical behavior on math_arch, with the GitLab dollar-masking policy updated below. md2xml selects pre- and postprocessors by converter and passes MathMode to them.

| Converter | Preprocessing currently performed | Postprocessing currently performed |
| --- | --- | --- |
| cmark | In off mode, cmarkpre leaves Markdown unchanged. In plain and typeset, it delegates to githubpre, which replaces recognized dollar-delimited math with collision-checked, zero-padded tokens such as `DOCMAKER_EQUATION_013`. | cmarkpost delegates to githubpost to repair any remaining Markdown emphasis and restore equation tokens in XML, then normalizes cmark MATLAB code blocks. |
| GitHub | In off mode, githubpre leaves Markdown unchanged. In plain and typeset, it replaces recognized dollar-delimited math with collision-checked, zero-padded tokens such as `DOCMAKER_EQUATION_013`. | githubpost repairs any remaining Markdown emphasis, restores equation tokens in XML, and normalizes GitHub MATLAB code blocks. |
| GitLab | gitlabpre leaves Markdown unchanged in every mode and warns about unescaped dollars in off mode. | gitlabpost unwraps native escaped-dollar spans, promotes image URLs, removes lazy-loading attributes and empty anchors, normalizes MATLAB code blocks, and retains existing mode-specific math handling. No placeholder restoration is required. |

GitLab escaped-dollar spans are now restored as literal dollar signs in every mode. Typeset mode uses structured KaTeX output as described above. cmark and GitHub do not create tokens for standalone escaped dollars. GitLab preprocessing changes neither source text nor source-position byte offsets; its warning distinguishes escaped from unescaped dollars using backslash parity. GitLab fenced math is not disabled.

The cmark and GitHub paths protect recognized equations before Markdown parsing, but their recognition remains best-effort and does not provide native math parsing.
The shared `docmaker.findmath` scanner follows the Pandoc dollar-delimiter rules recorded above. It returns ordered, nonoverlapping source ranges as inclusive indices into `char(md)`, with column vectors for the start positions, end positions, and inline/display types. Inline and display math can span multiple nonblank lines; blank lines and fenced or indented code blocks terminate expressions. When a dollar cannot close the current candidate, the scanner reconsiders it as a possible opener, so currency does not swallow a later equation. The closing-before-digit restriction applies only to inline math.

The scanner excludes inline code and recognizes standalone backtick and tilde code fences of three or more characters, with closing fences at least as long as their openers. Backslashes inside code spans are literal, and code spans cannot cross blank lines or code blocks. Its Markdown context handling remains limited: code blocks within lists and blockquotes, link destinations, and raw HTML are not fully parsed. Backtick math and fenced math recognition remain deferred.
## Proposed direction for future math work

This section records the current design discussion. These are recommendations for future work, not descriptions of implemented behavior or immutable requirements. The current implementation is summarized above.

### Priorities and architecture

- Local cmark-gfm is the primary target; more than 90% of future DocMaker usage is expected to use local conversion. The goal is correct local math handling, not identical output from all three converters.
- Prefer native cmark-gfm math recognition during parsing, before Markdown emphasis and other syntax can alter LaTeX. Investigate the available extension hooks first; inline and display math may need different mechanisms. The emoji extension is useful experience, but does not establish that the same hooks fit math.
- Continue using GitLab's native math recognition as a useful benchmark, while treating its returned HTML and syntax as converter-specific. Normalize its common math output without making every GitLab-specific representation a prerequisite.
- Keep GitHub support best-effort. Preserve working cases and escaped-dollar handling, but do not build a second Markdown parser solely to match GitHub. Reusing a local recognizer for GitHub source ranges is an optional future possibility.
- Keep the current renderer while improving local math parsing. If migrating to KaTeX, handle that separately so parser and renderer changes can be reviewed independently. Avoid substantial JavaScript abstraction unless a structured math representation makes it straightforward and useful.

### MathMode and initial local syntax

MathMode replaces the former Interpreter option and has three values:

| MathMode | Conversion behavior | Browser rendering |
| --- | --- | --- |
| off | Treat dollar-delimited text as ordinary Markdown | None |
| plain | Preserve recognized math source without typesetting | None |
| typeset | Preserve recognized math source for rendering | MathJax |

Use Pandoc's tex_math_dollars rules as the initial reference for $...$ inline math and $$...$$ display math. A future local recognizer should apply opening-space, closing-space, and closing-before-digit boundaries, respect escaped dollars and code contexts, and preserve original LaTeX source, including whitespace and line breaks. Literal dollars still need escaping where they could be ambiguous.

An earlier GitLab off-mode proposal used unused single-byte comma or semicolon markers. Broader probes found parsing and URL failures, and Unicode alternatives introduced collision and syntax-highlighting concerns. The adopted policy sends Markdown unchanged and warns about unescaped dollars; GitLab-specific fenced math is not disabled. GitHub remains best-effort.
### Compatibility, representation, and scope

- A local math extension should preserve the original expression and prevent Markdown interpretation inside recognized math, while continuing to leave code spans and code blocks as code.
- Keep the emitted HTML suitable for MathJax. A representation that carries the source expression and inline/display mode could be useful and less renderer-specific, if it is straightforward; do not build a large rendering abstraction for a possible future renderer change.
- Preserve current useful GitHub behavior and GitLab inline/display support, plus their non-math postprocessing. Document known differences rather than requiring exact cross-converter parity.
- Fenced `math` blocks, `\(...\)` and `\[...\]`, and GitLab-specific backtick forms are optional follow-up syntax. Full GitHub correctness, a shared Markdown-aware preprocessor, a separate recognition toggle in addition to `MathMode`, and a renderer change are deferred.
- Once native local recognition demonstrably protects LaTeX from Markdown transformations, reassess the cmark path's `<em>`-to-underscore repair. Keep any repair still needed for GitHub's best-effort path and retain escaped-dollar handling where it remains necessary.

### Suggested investigation and implementation sequence

1. Review the current converter functions and cmark-gfm extension APIs. Distinguish reproduced correctness defects from hypothetical edge cases. Prototype whether inline and display math can be recognized natively, preserve source, and emit output MathJax can consume. Report feasibility, technical risks, existing functionality, and which pre/post logic could be removed before undertaking substantial changes.
2. Implement the smallest coherent local extension for dollar-delimited inline and display math, with regression coverage for source preservation, delimiter boundaries, escapes, code contexts, and ordinary Markdown.
3. Verify all three `MathMode` values and existing GitHub and GitLab cases. Simplify local postprocessing only after tests demonstrate that the extension replaces the relevant repair; retain compatibility behavior that is still needed.
4. Review GitLab's `pre.js-render-math`, `code.js-render-math`, and backtick cases for small, useful fixes. Keep these optional and separate from completing local math support.
5. Document supported local syntax, MathMode behavior, escaping, converter differences, and known limitations as the implementation settles.

Regression coverage should include inline and display math, subscripts and asterisks in LaTeX, escaped dollars, currency-like text, code spans and fenced code, ordinary Markdown emphasis, multiple expressions, delimiter whitespace and digit boundaries, all three `MathMode` values, and preservation of existing GitHub/GitLab behavior.

## GitLab dollar-marker probes (December 2026)

These are historical exploratory findings for GitLab `MathMode="off"`, based on probes through the actual Markdown API. They record the marker alternatives considered before adopting the warning-only policy above. The investigation aimed to suppress GitLab math recognition while preserving ordinary Markdown parsing.

### Two kinds of dollar marker

CommonMark treats Unicode punctuation and symbols (general categories P and S) as punctuation when parsing emphasis. Backslash escapes, however, apply only to ASCII punctuation. Unescaped `$` and escaped `\$` therefore need different marker strategies.

| Purpose | Candidates | Probe status |
| --- | --- | --- |
| Unescaped `$` | `§` U+00A7, `¶` U+00B6, `†` U+2020, `‡` U+2021, `※` U+203B, `⁂` U+2042, `⁑` U+2051, `＄` U+FF04, `∗` U+2217 | All passed the tested emphasis, text, code, and URL cases |
| Escaped `\$` | `^`, `%`, `,`, `;`, `'`, `?`, `/`, `=` | Candidate ASCII escape markers; the caret path demonstrated GitLab escape metadata and restoration, but the whole set still needs broader testing |

For example, replacing `\$` with `\^` makes GitLab emit `<span data-escaped-char="">^</span>` in prose, while code retains the backslash. Restoring the marker and unwrapping that escape span gives `$` in prose and preserves `\$` in code. A Unicode marker does not trigger this escape handling and leaves an unwanted backslash in prose.

### Why other ASCII replacements failed

An unused character avoids collisions with source text, but may still change Markdown syntax, URL handling, or generated HTML. The following candidates are unsuitable as general replacements for unescaped dollars.

| Candidates | Observed problem |
| --- | --- |
| ASCII punctuation | Can introduce headings, images, emphasis, strikethrough, tables, mentions, footnotes, inline diffs, or HTML entities; some change bare-URL boundaries |
| `%` | URL normalization makes a masked `a%b` and `a%25b` both become `a%25b`, so simple restoration cannot distinguish original `a$b` from `a$25b` |
| Letters `J Q Z j q z` | Survive basic text, code, and URLs, but change underscore emphasis |
| Digits `0 4 8` | Change underscore emphasis and turn `$. item` into an ordered list |
| NUL (ASCII 0) | API rejects it with HTTP 400 |
| Tab (9), LF (10), CR (13), space (32) | Change whitespace or structure, break links, or lose markers |
| BEL (7), VT (11), FF (12), ESC (27), US (31), DEL (127) | Survive ordinary text but break Markdown links and become percent-encoded in URLs |
| U+E000, a Unicode private-use character | Survives text and URLs, but is not punctuation and changes underscore emphasis |

The emphasis distinction is visible in `$_x_$`. With math recognition off, ordinary Markdown produces `$<em>x</em>$`. Substituting a letter produces `Q_x_Q`, which is treated as a word containing underscores. Restoring dollars afterward cannot recover the missing emphasis. The tested Unicode punctuation and symbol candidates preserved the emphasis.

### Unicode probe results and remaining work

All nine Unicode punctuation and symbol candidates preserved dollars in prose, inline code, and ordinary fenced code after restoration. Markdown links, explicit autolinks, and bare URLs kept their structure. The tested entity, image, mention, footnote, inline-diff, and table probes introduced no unintended syntax or math recognition. Returned HTML parsed successfully as XML. These results establish feasibility for the tested cases, rather than universal safety.

Candidate selection must check that both the literal marker and its percent-encoded UTF-8 form are absent from the input, accounting for the case of hexadecimal digits. URL attributes can contain the encoded form while text contains the literal character, so restoration must handle both without modifying unrelated generated attributes.

Unicode markers occupy multiple UTF-8 bytes and shift GitLab's `data-sourcepos` offsets. The exploratory recommendation was to prioritize correct Markdown parsing and remove affected source-position attributes, using an unused `§` first with other tested characters as fallbacks. Later probes confirmed entity collisions (`&sect;`, `&#167;`, and `&#xA7;` become `§`) and changed JavaScript highlighting (`$foo` becomes an invalid marker-prefixed identifier). These concerns led to the warning-only policy rather than a Unicode implementation.

Escaped-dollar candidates still need broader coverage, including URLs, attributes, collisions, and backslash parity. Dollar masking does not disable fenced `math` blocks; those need separate handling. No converter implementation is changed by these notes.
