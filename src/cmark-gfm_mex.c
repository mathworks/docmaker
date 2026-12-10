/*
 * Thin MATLAB MEX gateway for cmark-gfm.
 *
 * cmark-gfm remains an unmodified BSD-2-Clause licensed submodule in
 * ext/cmark-gfm. This file contains only project-owned integration code.
 *
 * Copyright 2026 The MathWorks, Inc.
 */

#include "mex.h"

#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#include "cmark-gfm.h"
#include "cmark-gfm-core-extensions.h"
#include "emoji.h"
#include "math.h"
#include "matlab_link.h"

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

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    char *markdown;
    char *html;
    mxArray *html_char;
    mxArray *temporary_char;
    cmark_parser *parser;
    cmark_node *document;
    cmark_syntax_extension *extension;
    cmark_syntax_extension *matlab_links;
    static const char *extension_names[] = {
        "table", "strikethrough", "autolink", "tasklist", "emoji"
    };
    size_t i;
    int input_is_string;
    int math_mode = 0;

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
    parser = cmark_parser_new(CMARK_OPT_DEFAULT);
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
    mxFree(markdown);

    if (document == NULL) {
        cmark_parser_free(parser);
        mexErrMsgIdAndTxt("docmaker:OperationFailed",
            "cmark-gfm was unable to parse the Markdown input.");
    }

    matlab_links = docmaker_matlab_links(document);
    html = cmark_render_html(document,
        math_mode == 3 ? DOCMAKER_OPT_MATH_STRUCTURED :
            math_mode == 2 ? DOCMAKER_OPT_MATH_ESCAPED : CMARK_OPT_DEFAULT,
        cmark_parser_get_syntax_extensions(parser));
    cmark_parser_free(parser);
    cmark_node_free(document);
    cmark_syntax_extension_free(cmark_get_default_mem_allocator(),
        matlab_links);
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
}
