// Highlight supported code blocks emitted by the converter.
// Copyright 2026-2027 The MathWorks, Inc.

if (typeof hljs !== 'undefined') {
    document.querySelectorAll('main pre > code[class]').forEach(code => {
        const tag = /(?:^|\s)language-(\S+)/.exec(code.className);
        if (tag && code.children.length === 0 && hljs.getLanguage(tag[1])) {
            // Apply the token styles while keeping the existing <pre> layout.
            code.innerHTML = hljs.highlight(code.textContent, {language: tag[1]}).value;
        }
    });
}
