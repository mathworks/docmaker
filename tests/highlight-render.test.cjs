// Exercise the browser adapter with the vendored runtime and grammars.
// Copyright 2026-2027 The MathWorks, Inc.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const resources = path.join(__dirname, '../tbx/docmaker/resources');
const runtime = readScript('highlight.min.js');
const grammar = readScript('matlab.min.js');
const adapter = readScript('highlight-render.js');

function readScript(filename) {
    return new vm.Script(fs.readFileSync(path.join(resources, filename), 'utf8'), {filename});
}

function codeBlock(language, textContent, innerHTML) {
    const className = language ? `language-${language}` : '';
    return {className, textContent, innerHTML, children: []};
}

function render(codes, scripts = [runtime, grammar]) {
    const context = vm.createContext({document: {querySelectorAll(selector) {
        assert.equal(selector, 'main pre > code[class]');
        return codes;
    }}});
    for (const script of [...scripts, adapter]) {
        script.runInContext(context);
    }
}

function assertHighlighted(code, source, tokens) {
    for (const token of tokens) {
        assert.ok(code.innerHTML.includes(`class="hljs-${token}"`), token);
    }
    assert.doesNotMatch(code.innerHTML, /<tag>/);
    const entities = {amp: '&', lt: '<', gt: '>', quot: '"', '#x27': "'"};
    const text = code.innerHTML.replace(/<\/?span\b[^>]*>/g, '')
        .replace(/&(amp|lt|gt|quot|#x27);/g, (_, entity) => entities[entity]);
    assert.equal(text, source);
}

test('MATLAB tokens preserve the source text and escape HTML', () => {
    const source = '\n  if x > 1\n\tdisp("<tag> & text")  \n\n  % it\'s a comment\n  end ';
    const code = codeBlock('matlab', source);
    render([code]);

    assertHighlighted(code, source, ['keyword', 'comment', 'string', 'number']);
});

for (const tag of ['markdown', 'md']) {
    test(`${tag} tokens render with the base runtime and preserve the source text`, () => {
        const source = '\n# Heading\n\n**bold** and *italic*  \n\n[link](https://example.com)\n\n<tag> & text\n';
        const code = codeBlock(tag, source);
        const matlab = codeBlock('matlab', 'if x > 1', 'if x &gt; 1');
        render([matlab, code], [runtime]);

        assertHighlighted(code, source, ['section', 'strong', 'emphasis', 'link']);
        assert.equal(matlab.innerHTML, 'if x &gt; 1');
    });
}

test('CSS tokens render with the base runtime and preserve the source text', () => {
    const source = '\n/* comment */\n.callout {\n  color: #123456;\n  content: "<tag> & text";\n}\n';
    const code = codeBlock('css', source);
    render([code], [runtime]);

    assertHighlighted(code, source, ['comment', 'selector-class', 'attribute', 'number', 'string']);
});

test('registered aliases highlight alongside plain untagged and unknown code', () => {
    const source = 'def greet():\n    return "hello"\n';
    const python = codeBlock('py', source);
    const untagged = codeBlock('', source, source);
    const unknown = codeBlock('not-a-language', source, source);
    render([python, untagged, unknown], [runtime]);

    assertHighlighted(python, source, ['keyword', 'string']);
    assert.equal(untagged.innerHTML, source);
    assert.equal(unknown.innerHTML, source);
});

test('blocks with existing markup keep their markup', () => {
    const markup = '<span>if x &gt; 1</span>';
    const code = codeBlock('matlab', 'if x > 1', markup);
    code.children.push({});
    render([code]);
    assert.equal(code.innerHTML, markup);
});

test('code stays readable when highlighting scripts are unavailable', () => {
    const code = codeBlock('matlab', 'if x > 1', 'if x &gt; 1');
    render([code], []);
    assert.equal(code.innerHTML, 'if x &gt; 1');
});
