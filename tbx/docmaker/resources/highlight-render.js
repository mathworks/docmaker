// Highlight the MATLAB source blocks emitted by the converter.
// Copyright 2026 The MathWorks, Inc.

if (typeof hljs !== 'undefined' && hljs.getLanguage('matlab')) {
    document.querySelectorAll('main .highlight-source-matlab > pre > code.language-matlab')
        .forEach(code => {
            if (code.children.length === 0) {
                // Apply the token styles while keeping the existing <pre> layout.
                code.innerHTML = hljs.highlight(code.textContent, {language: 'matlab'}).value;
            }
        });
}
