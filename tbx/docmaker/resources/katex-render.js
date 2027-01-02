// Render the converter's structured math without scanning prose delimiters.
//
// Copyright 2026-2027 The MathWorks, Inc.
document.querySelectorAll('main .math[data-math-style]').forEach(element => {
    katex.render(element.textContent, element, {
        displayMode: element.dataset.mathStyle === 'display',
        // Disable trusted HTML commands and bound expansion and dimensions.
        trust: false,
        maxExpand: 1000,
        maxSize: 20,
        throwOnError: false,
        output: 'htmlAndMathml'
    });
});
