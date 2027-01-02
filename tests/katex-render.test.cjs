// Exercise the bundled KaTeX with options supplied by the real span adapter.
// Copyright 2026-2027 The MathWorks, Inc.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const katex = require('../tbx/docmaker/resources/katex.min.js');

const adapter = fs.readFileSync(
  path.join(__dirname, '../tbx/docmaker/resources/katex-render.js'), 'utf8');

// Capture the adapter's render request; renderToString needs no browser DOM.
function renderWithAdapter(source, style) {
  const element = {textContent: source, dataset: {mathStyle: style}};
  let markup;
  vm.runInNewContext(adapter, {
    document: {querySelectorAll: () => [element]},
    katex: {render(text, target, options) {
      assert.equal(target, element);
      assert.equal(options.displayMode, style === 'display');
      markup = katex.renderToString(text, options);
    }}
  });
  assert.equal(typeof markup, 'string');
  return markup;
}

const operators = {
  atan2: String.raw`\theta = \operatorname{atan2}(y,x)`,
  variance: String.raw`\operatorname{Var}(X)=\sigma^2`,
  mse: String.raw`\operatorname{MSE}=\frac{1}{n}\sum_{i=1}^{n}(y_i-\widehat{y}_i)^2`,
  compatibleAtan2: String.raw`\theta = \mathop{\mathrm{atan2}}\nolimits(y,x)`,
  compatibleVariance: String.raw`\mathop{\mathrm{Var}}\nolimits(X)=\sigma^2`,
  compatibleMse: String.raw`\mathop{\mathrm{MSE}}\nolimits=\frac{1}{n}\sum_{i=1}^{n}(y_i-\widehat{y}_i)^2`
};

for (const [name, source] of Object.entries(operators)) {
  for (const style of ['inline', 'display']) {
    test(`${name} renders as ${style}`, () => {
      const markup = renderWithAdapter(source, style);
      assert.doesNotMatch(markup, /class="katex-error"|mathcolor="#cc0000"/);
      assert.match(markup, /class="katex-mathml"/);
      assert.match(markup, /class="katex-html"/);
    });
  }
}

const matrices = {
  compact: String.raw`\det\begin{pmatrix}a&b\\c&d\end{pmatrix}=ad-bc,
\qquad
A\mathbf{v}=\lambda\mathbf{v}`,
  multiline: String.raw`\det\begin{pmatrix}
a & b \\
c & d
\end{pmatrix}=ad-bc,
\qquad
A\mathbf{v}=\lambda\mathbf{v}`
};

for (const [name, source] of Object.entries(matrices)) {
  test(`${name} matrix retains two rows and two columns`, () => {
    const markup = renderWithAdapter(source, 'display');
    assert.doesNotMatch(markup, /class="katex-error"|mathcolor="#cc0000"/);
    assert.equal((markup.match(/<mtr>/g) || []).length, 2);
    assert.equal((markup.match(/<mtd>/g) || []).length, 4);
  });
}

test('escaped dollar renders within a formula', () => {
  const markup = renderWithAdapter(String.raw`\text{price}=\$5`, 'inline');
  assert.doesNotMatch(markup, /class="katex-error"/);
  assert.match(markup, /<mi[^>]*>\$<\/mi><mn>5<\/mn>/);
});

test('unknown macros remain visible with error styling', () => {
  const markup = renderWithAdapter(String.raw`\docmakerUnknownMacro`, 'inline');
  assert.match(markup, /<mstyle mathcolor="#cc0000"><mtext>\\docmakerUnknownMacro<\/mtext>/);
});
