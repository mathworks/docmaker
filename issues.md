# Issues

## TODO

### LaTeX rendering

Please explain how LaTeX rendering is achieved and what postprocessing is performed on the returned GitHub and GitLab HTML to make it work with the MathJax library.

Then determine whether cmark differs from GitHub.

### Different conversion for different converters

We need an architecture (or at least a coding pattern) to handle converting Markdown to HTML for different converters.

The basic Markdown-to-HTML conversion is `cmarkmd2html` or `apimd2html(..., service)`. There is plenty in common between GitHub and GitLab, and the differences are parameterized using the config JSON files.

Then convert the HTML to XML. This mainly involves self-closing tags such as `br` and `img` so the HTML parses as XML.

Then postprocess the XML differently based on the converter response. Which converters need XML postprocessing? GitLab appears to need a few fixes, suggesting a convention such as `<converter><verb>xml`, e.g. `gitlabpostxml`.

Finally, write the XML to file. Should self-closing tags such as `br` and `img` be converted back?

### Turn GitLab output back to `$...$`

GitLab parses math and returns it as a span, which is helpful. However, MathJax ultimately operates on `$...$` delimiters. Should the delimiters be restored? If so, should they replace the spans or be added alongside them?

### Emojis as an extension

cmark-gfm has an extension mechanism. Is emoji conversion implemented as an extension? If not, why not?

Where are emojis converted, and where are they not converted?

Can emoji conversion be turned on or off? Could that be an input to the MEX, and how should it be exposed to MATLAB? GitHub and GitLab always convert emojis, so perhaps it should be an MEX option that MATLAB always enables.

### Math as an extension

How is math rendering handled now?

It appears to use regular expressions on the final HTML. Is that the best approach? Could math be handled at the XML level instead? Expressions may span multiple elements, and the converter introduces fake elements.

Ultimately, math handling might be better implemented as a cmark extension. GitLab documents how it treats math in Markdown, which could provide a specification. Compare that with observed GitHub behavior.

## DONE

### Emoji shortcodes after fenced code blocks handle LF and CRLF

With CRLF input, emoji shortcodes after a fenced code block were not expanded. The `src/emoji.c` preprocessor splits on LF but left the preceding CR in the line content. The closing-fence check rejected it and treated the rest of the document as code.

The fix excludes a CR immediately before LF from structural parsing and preserves the original CRLF in the output. Regression tests cover shortcodes inside and after fenced code and in tables with both LF and CRLF. The MEX build and full MATLAB test suite passed (32 tests).

Git's tracked files were mixed LF and CRLF; `core.autocrlf=true` caused CRLF worktree copies on Windows. MATLAB `fileread` preserves CRLF, while joining `readlines` with `newline()` produces LF.

### JSON lookup fields use `from`

The GitHub and GitLab configs now use `hostname.from` and `authentication.from` for the environment-variable or secrets-vault lookup identifiers. `apimd2html` reads the new fields; environment-first lookup, secrets fallback, and defaults are unchanged. The top-level `name` remains the service display label. Config tests verify the new identifiers and absence of the old nested fields.

### Changelog documents public API host settings

Replaced the Version 0.9.0 note about internal Markdown API helpers with separate GitHub and GitLab entries. They document `DOCMAKER_GITHUB_HOSTNAME` and `DOCMAKER_GITHUB_TOKEN` for the GitHub API, and `DOCMAKER_GITLAB_HOSTNAME` and `DOCMAKER_GITLAB_TOKEN` for the GitLab API, as environment variables or MATLAB Secrets. The conversion guide remains the detailed reference.
