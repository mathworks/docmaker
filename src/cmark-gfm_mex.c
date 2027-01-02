/*
 * Thin MATLAB MEX gateway for cmark-gfm.
 *
 * cmark-gfm remains an unmodified BSD-2-Clause licensed submodule in
 * ext/cmark-gfm. This file contains only project-owned integration code.
 *
 * Copyright 2026-2027 The MathWorks, Inc.
 */

#include "mex.h"

#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#include "cmark-gfm.h"
#include "cmark-gfm-core-extensions.h"
#include "emoji.h"
#include "math.h"

static int is_scalar_text(const mxArray *value)
{
    if (mxIsClass(value, "string")) {
        return mxIsScalar(value);
    }
    if (mxIsChar(value)) {
        return mxGetNumberOfElements(value) == 0 ||
            mxGetM(value) == 1 || mxGetN(value) == 1;
    }
    return 0;
}

static char *input_as_utf8(const mxArray *input, mxArray **temporary_char)
{
    const mxArray *char_input = input;

    *temporary_char = NULL;
    if (mxIsClass(input, "string")) {
        if (mexCallMATLAB(1, temporary_char, 1, (mxArray **)&input, "char") != 0) {
            mexErrMsgIdAndTxt("docmaker:OperationFailed",
                "Unable to convert the MATLAB string input to a character vector.");
        }
        char_input = *temporary_char;
    }

    return mxArrayToUTF8String(char_input);
}

typedef struct fence_warning {
    int line;
    int length;
    char character;
    struct fence_warning *next;
} fence_warning;

/* Fenced leaves occur in source order. Advance once, treating CRLF as one LF. */
static const char *source_line(const char **cursor, int *current, int target)
{
    while (*current < target && **cursor) {
        const char *p = *cursor;
        while (*p && *p != '\r' && *p != '\n') {
            ++p;
        }
        if (!*p) {
            return NULL;
        }
        if (*p++ == '\r' && *p == '\n') {
            ++p;
        }
        *cursor = p;
        ++*current;
    }
    return *current == target ? *cursor : NULL;
}

/* A closer is excluded from the literal but included in the source span.
 * Container exit can have the same span, so also check the terminal source
 * line and ensure it was not parsed as a following block outside the fence. */
static int fence_is_closed(cmark_node *node, int length, char character,
    int content_lines, const char *first)
{
    int start = cmark_node_get_start_line(node);
    int end = cmark_node_get_end_line(node);
    cmark_node *anchor, *next;
    const char *last, *run;
    if (!first || end - start != content_lines + 1) {
        return 0;
    }
    for (anchor = node; anchor; anchor = cmark_node_parent(anchor)) {
        next = cmark_node_next(anchor);
        if (next) {
            if (cmark_node_get_start_line(next) <= end) {
                return 0;
            }
            break;
        }
    }
    last = first;
    while (*last && *last != '\r' && *last != '\n') {
        ++last;
    }
    while (last > first && (last[-1] == ' ' || last[-1] == '\t')) {
        --last;
    }
    run = last;
    while (run > first && run[-1] == character) {
        --run;
    }
    return last - run >= length;
}

/* Collect diagnostics without warning while cmark owns native allocations. */
static fence_warning *unclosed_fences(cmark_node *document, const char *markdown)
{
    const char *cursor = markdown;
    int current_line = 1;
    fence_warning *warnings = NULL, **tail = &warnings;
    cmark_iter *iter = cmark_iter_new(document);
    cmark_event_type event;
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        cmark_node *node = cmark_iter_get_node(iter);
        int length, offset, content_lines = 0;
        char character;
        if (event != CMARK_EVENT_ENTER) {
            continue;
        }
        if (cmark_node_get_fenced(node, &length, &offset, &character)) {
            const char *literal = cmark_node_get_literal(node);
            for (; *literal; ++literal) {
                content_lines += *literal == '\n';
            }
        } else if (!cmark_gfm_math_get_fenced(node, &length, &character,
                &content_lines)) {
            continue;
        }
        if (!fence_is_closed(node, length, character, content_lines,
                source_line(&cursor, &current_line, cmark_node_get_end_line(node)))) {
            fence_warning *item = (fence_warning *)mxCalloc(1, sizeof(*item));
            item->line = cmark_node_get_start_line(node);
            item->length = length;
            item->character = character;
            *tail = item;
            tail = &item->next;
        }
    }
    cmark_iter_free(iter);
    return warnings;
}

static void warn_unclosed_fences(fence_warning *warnings)
{
    while (warnings) {
        fence_warning *next = warnings->next;
        int line = warnings->line, length = warnings->length;
        char character = warnings->character;
        mxFree(warnings);
        mexWarnMsgIdAndTxt("docmaker:UnclosedCodeFence",
            "Unclosed code fence opened at line %d. Close it with at least "
            "%d %s on their own line, with no language name.",
            line, length, character == '`' ? "backticks" : "tildes");
        warnings = next;
    }
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    char *markdown;
    char *html;
    mxArray *html_char;
    mxArray *temporary_char;
    cmark_parser *parser;
    cmark_node *document;
    cmark_syntax_extension *extension;
    static const char *extension_names[] = {
        "table", "strikethrough", "autolink", "tasklist", "emoji"
    };
    size_t i;
    int input_is_string;
    int math_mode = 0;
    fence_warning *warnings;

    if (nrhs < 1) {
        mexErrMsgIdAndTxt("MATLAB:narginchk:notEnoughInputs",
            "cmarkmd2html requires one input.");
    }
    if (nrhs > 2) {
        mexErrMsgIdAndTxt("MATLAB:narginchk:tooManyInputs",
            "cmarkmd2html accepts Markdown and an optional math mode (0, 1, 2, or 3).");
    }
    if (nlhs > 1) {
        mexErrMsgIdAndTxt("MATLAB:nargoutchk:tooManyOutputs",
            "cmarkmd2html returns at most one output.");
    }
    if (!is_scalar_text(prhs[0])) {
        mexErrMsgIdAndTxt("docmaker:InvalidValue",
            "Input must be a scalar MATLAB string or character vector.");
    }
    if (nrhs == 2) {
        if (!mxIsScalar(prhs[1]) || mxIsComplex(prhs[1]) ||
                (!mxIsNumeric(prhs[1]) && !mxIsLogical(prhs[1]))) {
            mexErrMsgIdAndTxt("docmaker:InvalidValue",
                "Math mode must be a real numeric scalar equal to 0, 1, 2, or 3, or a scalar logical.");
        }
        {
            double value = mxGetScalar(prhs[1]);
            if (value != 0 && value != 1 && value != 2 && value != 3) {
                mexErrMsgIdAndTxt("docmaker:InvalidValue",
                    "Math mode must equal 0 (off), 1 (literal), 2 (escaped), or 3 (structured).");
            }
            math_mode = (int)value;
        }
    }
    input_is_string = mxIsClass(prhs[0], "string");

    markdown = input_as_utf8(prhs[0], &temporary_char);
    if (markdown == NULL) {
        if (temporary_char != NULL) {
            mxDestroyArray(temporary_char);
        }
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "Unable to convert the Markdown input to UTF-8.");
    }

    if (temporary_char != NULL) {
        mxDestroyArray(temporary_char);
    }

    cmark_gfm_core_extensions_ensure_registered();
    cmark_gfm_emoji_extension_ensure_registered();
    parser = cmark_parser_new(CMARK_OPT_FOOTNOTES);
    if (parser == NULL) {
        mxFree(markdown);
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "Unable to allocate a cmark-gfm parser.");
    }

    for (i = 0; i < sizeof(extension_names) / sizeof(extension_names[0]); ++i) {
        extension = cmark_find_syntax_extension(extension_names[i]);
        if (extension == NULL || !cmark_parser_attach_syntax_extension(parser, extension)) {
            cmark_parser_free(parser);
            mxFree(markdown);
            mexErrMsgIdAndTxt("docmaker:Unavailable",
                "Unable to enable the requested cmark-gfm extension.");
        }
    }

    if (math_mode != 0 && !cmark_gfm_math_attach(parser)) {
        cmark_parser_free(parser);
        mxFree(markdown);
        mexErrMsgIdAndTxt("docmaker:Unavailable",
            "Unable to enable the cmark-gfm math extension.");
    }

    cmark_parser_feed(parser, markdown, strlen(markdown));
    document = cmark_parser_finish(parser);

    if (document == NULL) {
        cmark_parser_free(parser);
        mxFree(markdown);
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "cmark-gfm was unable to parse the Markdown input.");
    }

    warnings = unclosed_fences(document, markdown);
    mxFree(markdown);

    html = cmark_render_html(document,
        math_mode == 3 ? DOCMAKER_OPT_MATH_STRUCTURED :
            math_mode == 2 ? DOCMAKER_OPT_MATH_ESCAPED : CMARK_OPT_DEFAULT,
        cmark_parser_get_syntax_extensions(parser));
    cmark_parser_free(parser);
    cmark_node_free(document);
    if (html == NULL) {
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "cmark-gfm was unable to render HTML.");
    }

    html_char = mxCreateString(html);
    free(html);
    if (html_char == NULL) {
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "Unable to allocate the MATLAB HTML output.");
    }

    if (!input_is_string) {
        plhs[0] = html_char;
        warn_unclosed_fences(warnings);
        return;
    }

    plhs[0] = NULL;
    if (mexCallMATLAB(1, &plhs[0], 1, &html_char, "string") != 0) {
        mxDestroyArray(html_char);
        if (plhs[0] != NULL) {
            mxDestroyArray(plhs[0]);
            plhs[0] = NULL;
        }
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "Unable to convert the HTML output to a MATLAB string.");
    }
    mxDestroyArray(html_char);
    if (plhs[0] == NULL) {
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "Unable to allocate the MATLAB string output.");
    }
    warn_unclosed_fences(warnings);
}
