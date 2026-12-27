// Highlight supported code blocks emitted by the converter.
// Copyright 2026 The MathWorks, Inc.

if (typeof hljs !== 'undefined') {
    const selectors = {
        matlab: 'main .highlight-source-matlab > pre > code.language-matlab',
        markdown: 'main pre > code.language-markdown, main pre > code.language-md',
        css: 'main pre > code.language-css'
    };
    for (const [language, selector] of Object.entries(selectors)) {
        if (!hljs.getLanguage(language)) {
            continue;
        }
        document.querySelectorAll(selector).forEach(code => {
            if (code.children.length === 0) {
                // Apply the token styles while keeping the existing <pre> layout.
                code.innerHTML = hljs.highlight(code.textContent, {language}).value;
            }
        });
    }
}
