// Exercise the browser adapter with the vendored runtime and MATLAB grammar.
// Copyright 2026 The MathWorks, Inc.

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

function render(code, scripts = [runtime, grammar]) {
    const context = vm.createContext({document: {querySelectorAll(selector) {
        assert.equal(selector, 'main .highlight-source-matlab > pre > code.language-matlab');
        return [code];
    }}});
    for (const script of [...scripts, adapter]) {
        script.runInContext(context);
    }
}

test('MATLAB tokens preserve the source text and escape HTML', () => {
    const source = '\n  if x > 1\n\tdisp("<tag> & text")  \n\n  % it\'s a comment\n  end ';
    const code = {textContent: source, children: []};
    render(code);

    for (const token of ['keyword', 'comment', 'string', 'number']) {
        assert.ok(code.innerHTML.includes(`class="hljs-${token}"`), token);
    }
    assert.doesNotMatch(code.innerHTML, /<tag>/);
    const entities = {amp: '&', lt: '<', gt: '>', quot: '"', '#x27': "'"};
    const text = code.innerHTML.replace(/<\/?span\b[^>]*>/g, '')
        .replace(/&(amp|lt|gt|quot|#x27);/g, (_, entity) => entities[entity]);
    assert.equal(text, source);
});

test('blocks with existing markup keep their markup', () => {
    const markup = '<span>if x &gt; 1</span>';
    const code = {textContent: 'if x > 1', children: [{}], innerHTML: markup};
    render(code);
    assert.equal(code.innerHTML, markup);
});

test('code stays readable when highlighting scripts are unavailable', () => {
    const code = {textContent: 'if x > 1', children: [], innerHTML: 'if x &gt; 1'};
    render(code, []);
    render(code, [runtime]);
    assert.equal(code.innerHTML, 'if x &gt; 1');
});
