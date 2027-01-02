/*
 * MATLAB entry point shared by the standalone dirutils MEX sources.
 *
 * Copyright 2027 The MathWorks, Inc.
 */

#include "dirutils_mex.h"

#include <stdbool.h>
#include <stdlib.h>
#include <string.h>

/* Group exact spellings and keep folders with shared prefixes adjacent. */
static int compare_folders(const void *left, const void *right)
{
    const FolderRow *a = left;
    const FolderRow *b = right;
    size_t length = a->length < b->length ? a->length : b->length;
    if (length != 0) {
        int order = memcmp(a->text, b->text, length * sizeof(*a->text));
        if (order != 0) {
            return order;
        }
    }
    return (a->length > b->length) - (a->length < b->length);
}

/* Require name correction for a literal final query component. */
static bool check_names(const mxArray *query)
{
    if (query == NULL) {
        return false;
    }
    mxArray *chars = NULL;
    if (!mxIsChar(query)) {
        mxArray *argument = (mxArray *)query;
        if (mexCallMATLAB(1, &chars, 1, &argument, "char") != 0 || chars == NULL) {
            mxDestroyArray(chars);
            return true;
        }
        query = chars;
    }
    bool literal = true;
    const mxChar *text = mxGetChars(query);
    for (size_t i = mxGetNumberOfElements(query); i != 0; --i) {
        mxChar c = text[i - 1];
#ifdef _WIN32
        if (c == '\\') {
            break;
        }
        if (c == '?') {
            literal = false;
            break;
        }
#endif
        if (c == '/') {
            break;
        }
        if (c == '*') {
            literal = false;
            break;
        }
    }
    mxDestroyArray(chars);
    return literal;
}

/* Replace an owned field and release its previous value. */
void dirutils_replace_field(mxArray *listing, mwIndex row, int field, mxArray *value)
{
    mxArray *old = mxGetFieldByNumber(listing, row, field);
    mxSetFieldByNumber(listing, row, field, value);
    mxDestroyArray(old);
}

/* Apply a folder correction to the original rows and release the value. */
void dirutils_replace_folder(mxArray *listing, int field,
    const FolderRow *rows, size_t count, mxArray *value)
{
    if (value == NULL) {
        return;
    }
    if (mxGetNumberOfElements(value) != rows->length ||
            memcmp(mxGetChars(value), rows->text, rows->length * sizeof(mxChar)) != 0) {
        for (size_t i = 0; i < count; ++i) {
            dirutils_replace_field(listing, rows[i].row, field, mxDuplicateArray(value));
        }
    }
    mxDestroyArray(value);
}

/* Correct one group at a time, retaining the original row order. */
static void correct_listing(mxArray *listing, const mxArray *query, Spelling *proofs)
{
    int folder_field = mxGetFieldNumber(listing, "folder");
    int name_field = check_names(query) ? mxGetFieldNumber(listing, "name") : -1;
    size_t count = mxGetNumberOfElements(listing);
    FolderRow *rows = mxMalloc(count * sizeof(*rows));
    for (mwIndex i = 0; i < count; ++i) {
        const mxArray *folder = mxGetFieldByNumber(listing, i, folder_field);
        rows[i] = (FolderRow){mxGetChars(folder), mxGetNumberOfElements(folder), i};
        if (proofs != NULL) {
            proofs[i].name = name_field < 0;
        }
    }
    qsort(rows, count, sizeof(*rows), compare_folders);

    PathWorkspace *state = dirutils_create_path_workspace();
    for (size_t start = 0; start < count;) {
        size_t end = start + 1;
        while (end < count && compare_folders(rows + start, rows + end) == 0) {
            ++end;
        }
        dirutils_correct_group(listing, folder_field, name_field, rows + start,
            end - start, state, proofs);
        start = end;
    }
    dirutils_free_path_workspace(state);
    mxFree(rows);
}

/* Return one row per entry, with basename and parent spelling in that order. */
static mxArray *verification_matrix(Spelling *proofs, size_t count)
{
    mxArray *result = mxCreateLogicalMatrix(count, 2);
    mxLogical *values = mxGetLogicals(result);
    for (size_t i = 0; i < count; ++i) {
        values[i] = proofs[i].name;
        values[count + i] = proofs[i].folder;
    }
    mxFree(proofs);
    return result;
}

/* Forward dir arguments and errors. A single result also serves ans. */
static void list_directory(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    mxArray **args = mxMalloc((nrhs + 1) * sizeof(*args));
    args[0] = mxCreateString("dir");
    for (int i = 0; i < nrhs; ++i) {
        args[i + 1] = (mxArray *)prhs[i];
    }
    mxArray *error = mexCallMATLABWithTrap(1, plhs, nrhs + 1, args, "builtin");
    mxDestroyArray(args[0]);
    mxFree(args);
    if (error != NULL) {
        mexCallMATLAB(0, NULL, 1, &error, "throw");
        return;
    }
    size_t count = mxGetNumberOfElements(plhs[0]);
    Spelling *proofs = nlhs == 2 && count != 0 ? mxCalloc(count, sizeof(*proofs)) : NULL;
    if (count != 0) {
        /* An explicit query makes the count odd with name-value pairs. */
        correct_listing(plhs[0], nrhs % 2 != 0 ? prhs[0] : NULL, proofs);
    }
    if (nlhs == 2) {
        plhs[1] = verification_matrix(proofs, count);
    }
}

/* Report all unresolved paths using MATLAB text to preserve Unicode. */
static void report_missing(const mxArray *input, const mxArray *output, size_t count)
{
    mxArray *missing = mxCreateCellMatrix(1, count);
    size_t index = 0;
    for (size_t i = 0; i < mxGetNumberOfElements(output); ++i) {
        if (mxGetCell(output, i) == NULL) {
            mxSetCell(missing, index++, mxDuplicateArray(mxGetCell(input, i)));
        }
    }
    mxArray *join_args[] = {missing, mxCreateString("\n    ")};
    mxArray *joined;
    mexCallMATLAB(1, &joined, 2, join_args, "strjoin");
    mxArray *error_args[] = {mxCreateString("docmaker:NotFound"),
        mxCreateString("Path(s) not found:\n    %s"), joined};
    mexCallMATLAB(0, NULL, 3, error_args, "error");
}

/* Resolve concrete paths and retain the MATLAB string array shape. */
static mxArray *resolve_paths(const mxArray *paths, mxArray **verification)
{
    if (!mxIsClass(paths, "string")) {
        mexErrMsgIdAndTxt("docmaker:InvalidValue", "Paths must be a string array.");
    }
    mxArray *argument = (mxArray *)paths;
    mxArray *input;
    if (mexCallMATLAB(1, &input, 1, &argument, "cellstr") != 0) {
        mexErrMsgIdAndTxt("docmaker:InvalidValue", "Paths must be valid strings.");
    }
    if (mxIsEmpty(input)) {
        mxDestroyArray(input);
        if (verification != NULL) {
            *verification = verification_matrix(NULL, 0);
        }
        return mxDuplicateArray(paths);
    }
    size_t count = mxGetNumberOfElements(input);
    for (size_t i = 0; i < count; ++i) {
        const mxArray *value = mxGetCell(input, i);
        if (mxIsEmpty(value)) {
            mexErrMsgIdAndTxt("docmaker:InvalidValue", "Paths must be nonempty and nonmissing.");
        }
        const mxChar *text = mxGetChars(value);
        for (size_t j = 0; j < mxGetNumberOfElements(value); ++j) {
            if (text[j] == 0) {
                mexErrMsgIdAndTxt("docmaker:InvalidValue", "A path contains a null character.");
            }
        }
    }

    mxArray *output = mxCreateCellArray(mxGetNumberOfDimensions(input), mxGetDimensions(input));
    PathWorkspace *state = dirutils_create_path_workspace();
    Spelling *proofs = verification == NULL ? NULL : mxCalloc(count, sizeof(*proofs));
    size_t missing = 0;
    for (size_t i = 0; i < count; ++i) {
        mxArray *resolved = dirutils_resolve_path(mxGetCell(input, i), state,
            proofs == NULL ? NULL : proofs + i);
        if (resolved != NULL) {
            mxSetCell(output, i, resolved);
        } else {
            ++missing;
        }
    }
    dirutils_free_path_workspace(state);
    if (missing != 0) {
        report_missing(input, output, missing);
    }
    mxDestroyArray(input);

    mxArray *result;
    if (mexCallMATLAB(1, &result, 1, &output, "string") != 0) {
        mexErrMsgIdAndTxt("docmaker:OperationFailed", "Cannot convert the resolved paths to strings.");
    }
    mxDestroyArray(output);
    if (verification != NULL) {
        *verification = verification_matrix(proofs, count);
    }
    return result;
}

/* Dispatch the command, accepting a string scalar or a character row. */
void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    if (nrhs == 0) {
        mexErrMsgIdAndTxt("docmaker:InvalidValue", "Specify the dir or path command.");
    }
    const mxArray *command = prhs[0];
    mxArray *converted = NULL;
    if (mxIsClass(command, "string") && mxGetNumberOfElements(command) == 1) {
        mxArray *argument = (mxArray *)command;
        if (mexCallMATLAB(1, &converted, 1, &argument, "char") != 0) {
            mexErrMsgIdAndTxt("docmaker:InvalidValue", "Specify the dir or path command.");
        }
        command = converted;
    }
    if (!mxIsChar(command) || mxGetM(command) != 1) {
        mexErrMsgIdAndTxt("docmaker:InvalidValue", "Specify the dir or path command.");
    }
    const mxChar *text = mxGetChars(command);
    size_t length = mxGetNumberOfElements(command);
    bool is_dir = length == 3 && text[0] == 'd' && text[1] == 'i' && text[2] == 'r';
    bool is_path = length == 4 && text[0] == 'p' && text[1] == 'a' &&
        text[2] == 't' && text[3] == 'h';
    mxDestroyArray(converted);

    if (is_dir) {
        if (nlhs > 2) {
            mexErrMsgIdAndTxt("docmaker:InvalidValue", "Use at most two outputs.");
        }
        list_directory(nlhs, plhs, nrhs - 1, prhs + 1);
    } else if (is_path) {
        if (nrhs != 2 || nlhs > 2) {
            mexErrMsgIdAndTxt("docmaker:InvalidValue", "Use one path input and at most two outputs.");
        }
        plhs[0] = resolve_paths(prhs[1], nlhs == 2 ? plhs + 1 : NULL);
    } else {
        mexErrMsgIdAndTxt("docmaker:InvalidValue", "Specify the dir or path command.");
    }
}
