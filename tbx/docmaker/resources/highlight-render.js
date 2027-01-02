// Highlight supported code blocks emitted by the converter.
// Copyright 2026-2027 The MathWorks, Inc.

if (typeof hljs !== 'undefined') {
    // Map highlight.js token classes to GitHub Markdown token classes.
    const tokenMap = new Map([
        ['hljs-comment', {class: 'pl-c'}],
        ['hljs-keyword', {class: 'pl-k'}],
        ['hljs-number', {class: 'pl-c1'}],
        ['hljs-literal', {class: 'pl-c1'}],
        ['hljs-string', {class: 'pl-s'}],
        ['hljs-regexp', {class: 'pl-sr'}],
        // Reserve the variable color for ordinary variables.
        ['hljs-variable', {class: 'pl-v', selector: ':not(.language_)'}],
        ['hljs-title', {class: 'pl-en'}],
        // Tag ancestry distinguishes markup attributes from scopes such as object keys.
        ['hljs-name', {class: 'pl-ent', selector: '.hljs-tag *'}],
        ['hljs-attr', {class: 'pl-e', selector: '.hljs-tag *'}],
        ['hljs-selector-tag', {class: 'pl-ent'}],
        ['hljs-section', {class: 'pl-mh'}],
        ['hljs-bullet', {class: 'pl-ml'}],
        ['hljs-strong', {class: 'pl-mb'}],
        ['hljs-emphasis', {class: 'pl-mi'}],
        ['hljs-link', {class: 'pl-corl'}],
    ]);

    document.querySelectorAll('main pre > code[class]').forEach(code => {
        const tag = /(?:^|\s)language-(\S+)/.exec(code.className);
        // Highlight plain text blocks to preserve any existing token markup.
        if (tag && code.children.length === 0 && hljs.getLanguage(tag[1])) {
            code.innerHTML = hljs.highlight(code.textContent, {language: tag[1]}).value;
            code.querySelectorAll('span[class]').forEach(span => {
                // Iterate over a snapshot so replacing a scope preserves other classes.
                for (const scope of [...span.classList]) {
                    const rule = tokenMap.get(scope);
                    if (rule && (!rule.selector || span.matches(rule.selector))) {
                        span.classList.replace(scope, rule.class);
                    }
                }
            });
        }
    });
}
