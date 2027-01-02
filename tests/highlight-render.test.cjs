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
const copyCode = readScript('copycode.js');

function readScript(filename) {
    return new vm.Script(fs.readFileSync(path.join(resources, filename), 'utf8'), {filename});
}

function codeBlock(language, textContent, innerHTML) {
    const className = language ? `language-${language}` : '';
    let parts;
    return {
        className,
        children: [],
        get textContent() { return parts ? sourceText(this.innerHTML) : textContent; },
        get innerHTML() {
            return parts ? parts.map(part => typeof part === 'string' ? part :
                `<span class="${part.classes.join(' ')}">`).join('') : innerHTML;
        },
        set innerHTML(value) { innerHTML = value; parts = undefined; },
        querySelectorAll(selector) {
            assert.equal(selector, 'span[class]');
            const spans = [];
            let parent;
            // Model the nested spans emitted by highlight.js.
            parts = innerHTML.split(/(<span class="[^"]+">|<\/span>)/).map(part => {
                if (part === '</span>') {
                    parent = parent.parent;
                    return part;
                }
                const opening = /^<span class="([^"]+)">$/.exec(part);
                if (!opening) return part;
                const classes = opening[1].split(' ');
                const span = {
                    classes,
                    parent,
                    classList: {
                        [Symbol.iterator]() { return classes.values(); },
                        replace(from, to) { classes[classes.indexOf(from)] = to; },
                    },
                    matches(selector) {
                        if (selector === ':not(.language_)') return !classes.includes('language_');
                        assert.equal(selector, '.hljs-tag *');
                        for (let ancestor = this.parent; ancestor; ancestor = ancestor.parent) {
                            if (ancestor.classes.includes('hljs-tag')) return true;
                        }
                        return false;
                    },
                };
                spans.push(span);
                parent = span;
                return span;
            });
            return spans;
        },
    };
}

function render(codes, scripts = [runtime, grammar]) {
    const context = vm.createContext({document: {
        querySelectorAll(selector) {
            assert.equal(selector, 'main pre > code[class]');
            return codes;
        },
    }});
    for (const script of [...scripts, adapter]) {
        script.runInContext(context);
    }
}

function sourceText(html) {
    const entities = {amp: '&', lt: '<', gt: '>', quot: '"', '#x27': "'"};
    return html.replace(/<\/?span\b[^>]*>/g, '')
        .replace(/&(amp|lt|gt|quot|#x27);/g, (_, entity) => entities[entity]);
}

function assertHighlighted(code, source, tokens) {
    for (const token of tokens) {
        assert.ok(code.innerHTML.includes(`class="${token}"`), token);
    }
    assert.doesNotMatch(code.innerHTML, /<tag>/);
    assert.equal(code.textContent, source);
}

test('MATLAB tokens preserve the source text and escape HTML', () => {
    const source = '\n  if x > 1\n\tdisp("<tag> & text")  \n\n  % it\'s a comment\n  end ';
    const code = codeBlock('matlab', source);
    render([code]);

    assertHighlighted(code, source, ['pl-k', 'pl-c', 'pl-s', 'pl-c1', 'hljs-built_in']);
    assert.ok(code.innerHTML.includes('<span class="hljs-built_in">disp</span>'));
    assert.equal(code.className, 'language-matlab');
});

for (const tag of ['markdown', 'md']) {
    test(`${tag} tokens render with the base runtime and preserve the source text`, () => {
        const source = '\n# Heading\n\n**bold** and *italic*  \n\n- [link](https://example.com)\n\n<tag> & text\n';
        const code = codeBlock(tag, source);
        const matlab = codeBlock('matlab', 'if x > 1', 'if x &gt; 1');
        render([matlab, code], [runtime]);

        assertHighlighted(code, source, ['pl-mh', 'pl-mb', 'pl-mi', 'pl-ml', 'pl-corl']);
        assert.equal(matlab.innerHTML, 'if x &gt; 1');
    });
}

test('CSS tokens render with the base runtime and preserve the source text', () => {
    const source = '\n/* comment */\na.callout {\n  color: #123456;\n  content: "<tag> & text";\n}\n';
    const code = codeBlock('css', source);
    render([code], [runtime]);

    assertHighlighted(code, source, ['pl-c', 'pl-ent', 'hljs-selector-class', 'hljs-attribute', 'pl-c1', 'pl-s']);
});

test('HTML tag and attribute names are translated inside the outer tag span', () => {
    const source = '<a href="https://example.com/?x=1&y=2">tag</a>';
    const code = codeBlock('html', source);
    render([code], [runtime]);

    assertHighlighted(code, source, ['hljs-tag', 'pl-ent', 'pl-e', 'pl-s']);
    assert.match(code.innerHTML, /<span class="hljs-tag">&lt;<span class="pl-ent">a<\/span> <span class="pl-e">href<\/span>/);
    assert.doesNotMatch(code.innerHTML, /hljs-name|hljs-attr/);
});

test('JavaScript title modifiers and scopes outside selector rules are preserved', () => {
    const source = 'class Child extends Parent { greet() { return this.value; } }\n' +
        'const match = /word+/g;\nconst node = {href: true};';
    const code = codeBlock('javascript', source);
    render([code], [runtime]);

    assertHighlighted(code, source, ['pl-en class_', 'pl-en class_ inherited__',
        'pl-en function_', 'hljs-variable language_', 'hljs-attr', 'pl-c1', 'pl-sr']);
    assert.doesNotMatch(code.innerHTML, /hljs-title|pl-v|pl-e">/);
});

test('ordinary variables are translated while language variables keep their scope', () => {
    const source = '<?php $variable = true; $this->method(); ?>';
    const code = codeBlock('php', source);
    render([code], [runtime]);

    assertHighlighted(code, source, ['pl-v', 'hljs-variable language_', 'pl-en function_ invoke__']);
});

test('registered aliases highlight alongside plain untagged and unknown code', () => {
    const source = 'def greet():\n    return "hello"\n';
    const python = codeBlock('py', source);
    const untagged = codeBlock('', source, source);
    const unknown = codeBlock('not-a-language', source, source);
    render([python, untagged, unknown], [runtime]);

    assertHighlighted(python, source, ['pl-k', 'pl-s']);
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

function copyFixture(clipboard, fallback, selectText = () => {},
    sourceText = '\n  x = 1   \n    disp(x) \n') {
    function element(tagName) {
        const classes = new Set();
        return {
            tagName, attributes: {}, listeners: {}, style: {}, textContent: '', title: '',
            classList: {
                add(name) { classes.add(name); },
                toggle(name, enabled) { enabled ? classes.add(name) : classes.delete(name); },
                contains(name) { return classes.has(name); },
            },
            addEventListener(name, listener) { this.listeners[name] = listener; },
            setAttribute(name, value) { this.attributes[name] = value; },
        };
    }
    const source = element('CODE');
    source.textContent = sourceText;
    const children = [source];
    const pre = Object.assign(element('PRE'), {
        firstElementChild: source,
        childNodes: children,
        closest() { return null; },
        appendChild(child) { children.push(child); },
    });
    let selected;
    let focused = false;
    const activeElement = {focus() { focused = true; }};
    const document = {
        activeElement,
        body: {
            appendChild(textarea) { selected = textarea; },
            removeChild(textarea) { assert.equal(textarea, selected); selected = undefined; },
        },
        querySelectorAll() { return [pre]; },
        addEventListener() {},
        createElement(tag) {
            return {
                ...element(tag),
                select() {
                    assert.equal(this, selected);
                    selectText();
                },
            };
        },
        execCommand(command) {
            assert.equal(command, 'copy');
            return fallback(selected.value);
        },
    };
    const timers = new Map();
    let nextTimer = 0;
    copyCode.runInNewContext({
        document, navigator: {clipboard}, console: {log() {}, error() {}},
        setTimeout(callback, delay) {
            const id = ++nextTimer;
            timers.set(id, {callback, delay});
            return id;
        },
        clearTimeout(id) { timers.delete(id); },
    });
    const [, button, tooltip, status] = children;
    return {
        button, tooltip, status, timers,
        restore() {
            assert.equal(timers.size, 1);
            const [[id, {callback, delay}]] = timers;
            assert.equal(delay, 2000);
            timers.delete(id);
            callback();
        },
        focusRestored() { return focused; },
        hasTemporaryTextarea() { return selected !== undefined; },
    };
}

test('copying highlighted code preserves source characters and existing whitespace handling', async () => {
    const source = '\n  if x > 1  \n    disp("<tag> & text")\n  end\n';
    const code = codeBlock('matlab', source);
    render([code]);

    const {button, status} = copyFixture(undefined, text => {
        assert.equal(text, 'if x > 1\n    disp("<tag> & text")\n  end');
        return true;
    }, undefined, code.textContent);
    await button.onclick();
    assert.equal(status.textContent, 'Copied!');
});

test('copy success waits for the clipboard, then announces and restores the icon', async () => {
    let resolveWrite;
    const fixture = copyFixture({writeText(text) {
        assert.equal(text, 'x = 1\n    disp(x)');
        return new Promise(resolve => { resolveWrite = resolve; });
    }});
    const {button, tooltip, status} = fixture;
    const copyIcon = button.innerHTML;
    const pending = button.onclick();
    assert.equal(button.title, '');
    assert.equal(tooltip.textContent, 'Copy code');
    assert.equal(tooltip.attributes['aria-hidden'], 'true');
    assert.equal(status.attributes.role, 'status');
    assert.equal(status.textContent, '');

    resolveWrite();
    await pending;
    assert.equal(button.title, '');
    assert.equal(tooltip.textContent, 'Copied!');
    assert.equal(tooltip.hidden, false);
    assert.equal(status.textContent, 'Copied!');
    assert.equal(button.attributes['aria-label'], 'Copy code to clipboard');
    assert.ok(button.classList.contains('is-copied'));
    assert.match(button.innerHTML, /M13\.78 4\.22/);
    fixture.restore();
    assert.equal(button.innerHTML, copyIcon);
    assert.equal(tooltip.textContent, 'Copy code');
    assert.equal(tooltip.hidden, true);
    assert.equal(status.textContent, '');

    button.listeners.mouseenter();
    assert.equal(tooltip.hidden, false);
});

test('repeat copies keep feedback pending and restart the timer on success', async () => {
    const writes = [];
    const fixture = copyFixture({writeText(text) {
        assert.equal(text, 'x = 1\n    disp(x)');
        return new Promise(resolve => { writes.push(resolve); });
    }});
    const {button, tooltip, status, timers} = fixture;
    const first = button.onclick();
    writes[0]();
    await first;
    const [initialTimer] = timers.keys();

    const second = button.onclick();
    assert.ok(button.classList.contains('is-copied'));
    assert.deepEqual([...timers.keys()], [initialTimer]);
    writes[1]();
    await second;
    assert.equal(status.textContent, 'Copied!');
    assert.ok(!timers.has(initialTimer));

    const third = button.onclick();
    fixture.restore();
    assert.equal(tooltip.hidden, true);
    assert.equal(status.textContent, '');
    writes[2]();
    await third;
    assert.equal(tooltip.hidden, false);
    assert.equal(status.textContent, 'Copied!');
    fixture.restore();
});

test('a superseded write cannot replace the latest failure feedback', async () => {
    const writes = [];
    const {button, status, timers} = copyFixture({writeText() {
        return new Promise((resolve, reject) => { writes.push({resolve, reject}); });
    }}, () => false);
    const first = button.onclick();
    const second = button.onclick();
    writes[1].reject(new Error('Clipboard write denied'));
    await second;
    const [failureTimer] = timers.keys();

    writes[0].resolve();
    await first;
    assert.equal(status.textContent, 'Copy failed');
    assert.ok(!button.classList.contains('is-copied'));
    assert.deepEqual([...timers.keys()], [failureTimer]);
});

for (const copied of [true, false]) {
    test(`offline clipboard fallback reports ${copied ? 'success' : 'failure'} and restores focus`, async () => {
        const fixture = copyFixture(undefined, text => {
            assert.equal(text, 'x = 1\n    disp(x)');
            return copied;
        });
        await fixture.button.onclick();
        assert.equal(fixture.button.classList.contains('is-copied'), copied);
        assert.equal(fixture.button.title, '');
        assert.equal(fixture.tooltip.textContent, copied ? 'Copied!' : 'Copy failed');
        assert.equal(fixture.status.textContent, copied ? 'Copied!' : 'Copy failed');
        assert.ok(fixture.focusRestored());
    });
}

test('a denied clipboard write can succeed using the fallback', async () => {
    const fixture = copyFixture({async writeText() {
        throw new Error('Clipboard write denied');
    }}, text => {
        assert.equal(text, 'x = 1\n    disp(x)');
        return true;
    });

    await fixture.button.onclick();
    assert.equal(fixture.status.textContent, 'Copied!');
    assert.ok(fixture.focusRestored());
    assert.equal(fixture.hasTemporaryTextarea(), false);
});

test('a fallback selection error reports failure and cleans up', async () => {
    const fixture = copyFixture({async writeText() {
        throw new Error('Clipboard write denied');
    }}, undefined, () => {
        throw new Error('Unable to select the textarea');
    });

    await fixture.button.onclick();
    assert.equal(fixture.status.textContent, 'Copy failed');
    assert.ok(fixture.focusRestored());
    assert.equal(fixture.hasTemporaryTextarea(), false);
});
