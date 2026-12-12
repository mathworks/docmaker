# Math playground verification

The playground in [`demo/math.md`](../demo/math.md) combines native math
recognition with DocMaker's structured KaTeX rendering. GitHub's website
renderer has its own macro restrictions and Markdown preprocessing, so it
must be checked separately from the local pipeline. See [issue #73](https://github.com/mathworks/docmaker/issues/73).

## Automated checks

Run the MATLAB suite from the repository root with the DocMaker project open:

```matlab
buildtool test
```

Run the standalone renderer checks with Node.js 20 or later:

```sh
node --test tests/katex-render.test.cjs
```

The Node tests execute the actual span adapter with a minimal DOM substitute
and render its requests using the bundled KaTeX `renderToString`. They check
both operator forms, compact and multiline matrix rows, and escaped dollars.
They also check that an unknown macro remains visible with error styling.
They need no npm packages and add no MATLAB runtime dependency. Real browser
layout, DOM mutation, and resource loading are checked separately below.

## Coverage map

| Behavior | Automated coverage |
| --- | --- |
| Original and compatible named operators | `tdocconvert` operator cases and the standalone KaTeX tests |
| Exact five dollar-boundary probes in all three modes | `tdocconvert.tLiteralProbesInEveryMode` |
| Unmatched dollars in separate paragraphs | `tdocconvert.tUnmatchedDollarsStayWithinParagraphs` |
| Escaped prices, delimiters, and subscripts | `tdocconvert` literal cases |
| Unescaped prices beside valid math and backtick controls | `tdocconvert.tCurrencyAndMathControls` |
| Escaped dollar inside a formula | `tdocconvert.tEscapedPricePreservesTypesetSource` and the KaTeX tests |
| Compact matrix row separator | `tdocconvert.tCompactMatrixPreservesRowSeparator` and the KaTeX tests |
| Heading/list/table/paragraph boundaries | `tMathExtension` boundary cases |
| Nested lists, task lists, blockquotes, and code in containers | `tMathExtension` container cases and container code cases |
| Backtick syntax, math fences, blank lines, and line endings | `tMathExtension` backtick and fence variant cases |
| Raw HTML, links, images, attributes, and protected code | `tMathExtension` raw HTML/link cases and `tMarkdownConversion` |
| Local styles, scripts, fonts, and per-page inclusion | Existing `tdocconvert` resource tests |

The added cases assert source preservation, span counts/styles, and visible
text. They do not use whole-page snapshots or scanner-versus-converter parity.

## Browser checks

Copy `demo/math.md` into three temporary folders and run `docconvert` with
`MathMode="off"`, `"plain"`, and `"typeset"` respectively. Use each temporary
folder as `Root`, then open its generated `math.html` in a browser offline.

- `off` uses ordinary Markdown parsing; `plain` protects recognized math
  source without typesetting. Neither loads KaTeX or emits structured math spans.
- `typeset` renders every structured span without errors. Inline/display
  layout, tables, lists, quotes, and the two-row determinant matrix look correct.
- The five invalid probes and unescaped prices remain literal. Valid controls
  typeset, including the backtick control followed by an ordinary `2`.
- Escaped prose dollars are visible, the formula containing a dollar renders,
  and code spans, fences, and indented code remain unrendered.
- Local scripts, stylesheets, and fonts load without network access.

Check the live compatibility examples in issue #73 on GitHub. All four
expressions must render without an error, and the determinant matrix must
have two rows. Preserve the original `\operatorname` and compact matrix cases
in local tests; GitHub-specific restrictions do not change local KaTeX support.
