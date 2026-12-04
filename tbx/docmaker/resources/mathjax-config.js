// MathJax configuration
//
// Copyright 2026 The MathWorks, Inc.
window.MathJax = {
    tex: {
        inlineMath: [['$', '$']],
        displayMath: [['$$', '$$']]
    },
    // Disable semantic enrichment and its dependent speech and braille
    // features; DocMaker does not bundle the required SRE worker assets.
    options: {
        menuOptions: {
            settings: {
                enrich: false
            }
        }
    }
};
