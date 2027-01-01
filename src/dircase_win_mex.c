/*
 * Windows directory listings in stored case.
 *
 * listing = dircase(...) calls MATLAB's built-in dir once with the
 * supplied arguments and corrects the folder and name fields in the
 * returned struct. With no assigned output, the struct goes into ans.
 *
 * Preserve dir's row order, metadata, and duplicate rows. Resolve each
 * distinct folder spelling once, following symbolic links. Skip name
 * lookups when the final query component contains * or ?. Keep the
 * supplied spelling wherever a lookup cannot recover it.
 *
 * On Windows, follow junctions and return ordinary drive or UNC paths.
 * Drive letters are uppercase. UNC server and share names are lowercase.
 *
 * Build with mex -output dircase src/dircase_win_mex.c.
 *
 * Copyright 2027 The MathWorks, Inc.
 */

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include "mex.h"

#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

enum { PATH_CAPACITY = 32768 };

typedef struct {
    const mxChar *text;
    size_t length;
    mwIndex row;
} FolderRow;

/* Compare UTF-16 length and then raw bytes to group equal spellings. */
static int compare_folders(const void *left, const void *right)
{
    const FolderRow *a = left;
    const FolderRow *b = right;
    if (a->length != b->length) {
        return a->length < b->length ? -1 : 1;
    }
    return a->length == 0 ? 0 :
        memcmp(a->text, b->text, a->length * sizeof(*a->text));
}

/* Make a char row vector from UTF-16 filesystem text. */
static mxArray *make_chars(const WCHAR *text, size_t length)
{
    mwSize shape[] = {1, length};
    mxArray *value = mxCreateCharArray(2, shape);
    memcpy(mxGetChars(value), text, length * sizeof(*text));
    return value;
}

/* Keep an existing device prefix and add an extended prefix to
 * ordinary drive and UNC paths for lookup. */
static size_t make_lookup_path(const FolderRow *folder, WCHAR *out)
{
    if (folder->length == 0 || folder->length >= PATH_CAPACITY) {
        return 0;
    }
    const mxChar *text = folder->text;
    bool unc = folder->length >= 2 && text[0] == L'\\' && text[1] == L'\\';
    bool device = unc && folder->length >= 4 && text[3] == L'\\' &&
        (text[2] == L'?' || text[2] == L'.');
    size_t prefix = 0;
    size_t skip = 0;
    if (!device) {
        prefix = unc ? 8 : 4;
        skip = unc ? 2 : 0;
        memcpy(out, unc ? L"\\\\?\\UNC\\" : L"\\\\?\\", prefix * sizeof(*out));
    }
    size_t length = prefix + folder->length - skip;
    if (length >= PATH_CAPACITY) {
        return 0;
    }
    memcpy(out + prefix, text + skip, (folder->length - skip) * sizeof(*out));
    out[length] = L'\0';
    return length;
}

/* Format the UNC target with a lowercase server and share. */
static mxArray *ordinary_unc(const WCHAR *server, size_t length)
{
    const WCHAR *server_end = wcschr(server, L'\\');
    if (server_end == NULL || server_end == server || server_end[1] == L'\0') {
        return NULL;
    }
    const WCHAR *suffix = wcschr(server_end + 1, L'\\');
    if (suffix == NULL) {
        suffix = server + length;
    }
    int root_length = (int)(suffix - server);
    int mapped = LCMapStringEx(LOCALE_NAME_INVARIANT, LCMAP_LOWERCASE,
        server, root_length, NULL, 0, NULL, NULL, 0);
    if (mapped == 0) {
        return NULL;
    }
    size_t suffix_length = length - root_length;
    mwSize shape[] = {1, 2 + mapped + suffix_length};
    mxArray *value = mxCreateCharArray(2, shape);
    mxChar *out = mxGetChars(value);
    out[0] = L'\\';
    out[1] = L'\\';
    if (!LCMapStringEx(LOCALE_NAME_INVARIANT, LCMAP_LOWERCASE,
            server, root_length, (WCHAR *)(out + 2), mapped, NULL, NULL, 0)) {
        mxDestroyArray(value);
        return NULL;
    }
    memcpy(out + 2 + mapped, suffix, suffix_length * sizeof(*out));
    return value;
}

/* Remove the device prefix and normalize the drive letter or UNC root. */
static mxArray *ordinary_folder(const WCHAR *path, size_t length)
{
    if (length >= 8 && _wcsnicmp(path + 4, L"UNC\\", 4) == 0) {
        return ordinary_unc(path + 8, length - 8);
    }
    if (length < 7 || path[5] != L':' || path[6] != L'\\') {
        return NULL;
    }
    mxArray *value = make_chars(path + 4, length - 4);
    mxChar *drive = mxGetChars(value);
    if (*drive >= L'a' && *drive <= L'z') {
        *drive -= L'a' - L'A';
    }
    return value;
}

/* Resolve the opened folder through links, using the supplied path if
 * the target is unavailable. */
static mxArray *correct_folder(const WCHAR *lookup, size_t length, WCHAR *target)
{
    HANDLE entry = CreateFileW(lookup, 0,
        FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
        OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, NULL);
    mxArray *value = NULL;
    if (entry != INVALID_HANDLE_VALUE) {
        DWORD size = GetFinalPathNameByHandleW(entry, target, PATH_CAPACITY,
            FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
        CloseHandle(entry);
        if (size != 0 && size < PATH_CAPACITY) {
            value = ordinary_folder(target, size);
        }
    }
    return value != NULL ? value : ordinary_folder(lookup, length);
}

/* Replace an owned struct field, releasing its previous value. */
static void replace_field(mxArray *listing, mwIndex row, int field, mxArray *value)
{
    mxArray *old = mxGetFieldByNumber(listing, row, field);
    mxSetFieldByNumber(listing, row, field, value);
    mxDestroyArray(old);
}

/* Recover the stored leaf spelling while preserving dot entries. */
static void correct_name(mxArray *listing, mwIndex row, int field,
    WCHAR *lookup, size_t folder_length)
{
    const mxArray *value = mxGetFieldByNumber(listing, row, field);
    const mxChar *name = mxGetChars(value);
    size_t length = mxGetNumberOfElements(value);
    size_t start = folder_length + (lookup[folder_length - 1] != L'\\');
    if (length == 0 || length >= PATH_CAPACITY - start ||
            (name[0] == L'.' && (length == 1 || (length == 2 && name[1] == L'.')))) {
        return;
    }
    lookup[start - 1] = L'\\';
    memcpy(lookup + start, name, length * sizeof(*lookup));
    lookup[start + length] = L'\0';
    WIN32_FIND_DATAW found;
    HANDLE search = FindFirstFileW(lookup, &found);
    lookup[folder_length] = L'\0';
    if (search == INVALID_HANDLE_VALUE) {
        return;
    }
    FindClose(search);
    size_t stored = wcslen(found.cFileName);
    if (stored != length || memcmp(name, found.cFileName, length * sizeof(*name)) != 0) {
        replace_field(listing, row, field, make_chars(found.cFileName, stored));
    }
}

/* Require a name lookup when the final query component is literal. */
static bool check_names(const mxArray *query)
{
    const mxArray *chars = query;
    mxArray *converted = NULL;
    if (!mxIsChar(query)) {
        mxArray *argument = (mxArray *)query;
        if (mexCallMATLAB(1, &converted, 1, &argument, "char") != 0 ||
                converted == NULL) {
            mxDestroyArray(converted);
            return true;
        }
        chars = converted;
    }
    bool literal = true;
    const mxChar *text = mxGetChars(chars);
    for (size_t i = mxGetNumberOfElements(chars); i != 0; --i) {
        mxChar c = text[i - 1];
        if (c == L'\\' || c == L'/') {
            break;
        }
        if (c == L'*' || c == L'?') {
            literal = false;
            break;
        }
    }
    mxDestroyArray(converted);
    return literal;
}

/* Resolve each folder group, then write corrections at original indices. */
static void correct_listing(mxArray *listing, bool check_leaf)
{
    size_t count = mxGetNumberOfElements(listing);
    int folder_field = mxGetFieldNumber(listing, "folder");
    int name_field = mxGetFieldNumber(listing, "name");
    FolderRow *rows = mxMalloc(count * sizeof(*rows));
    for (mwIndex i = 0; i < count; ++i) {
        const mxArray *folder = mxGetFieldByNumber(listing, i, folder_field);
        rows[i] = (FolderRow){mxGetChars(folder), mxGetNumberOfElements(folder), i};
    }
    qsort(rows, count, sizeof(*rows), compare_folders);

    WCHAR *lookup = mxMalloc(PATH_CAPACITY * sizeof(*lookup));
    WCHAR *target = mxMalloc(PATH_CAPACITY * sizeof(*target));
    for (size_t start = 0; start < count;) {
        size_t end = start + 1;
        while (end < count && compare_folders(rows + start, rows + end) == 0) {
            ++end;
        }
        size_t length = make_lookup_path(rows + start, lookup);
        if (length != 0) {
            mxArray *folder = correct_folder(lookup, length, target);
            if (folder != NULL && mxGetNumberOfElements(folder) == rows[start].length &&
                    memcmp(mxGetChars(folder), rows[start].text,
                        rows[start].length * sizeof(mxChar)) == 0) {
                mxDestroyArray(folder);
                folder = NULL;
            }
            for (size_t i = start; i < end; ++i) {
                if (check_leaf) {
                    correct_name(listing, rows[i].row, name_field, lookup, length);
                }
                if (folder != NULL) {
                    replace_field(listing, rows[i].row, folder_field, mxDuplicateArray(folder));
                }
            }
            mxDestroyArray(folder);
        }
        start = end;
    }
    mxFree(target);
    mxFree(lookup);
    mxFree(rows);
}

/* Forward dir's arguments and errors. A single result also serves ans. */
void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    mxArray **args = mxMalloc((nrhs + 1) * sizeof(*args));
    args[0] = mxCreateString("dir");
    for (int i = 0; i < nrhs; ++i) {
        args[i + 1] = (mxArray *)prhs[i];
    }
    mxArray *error = mexCallMATLABWithTrap(nlhs > 1 ? nlhs : 1,
        plhs, nrhs + 1, args, "builtin");
    mxDestroyArray(args[0]);
    mxFree(args);
    if (error != NULL) {
        mexCallMATLAB(0, NULL, 1, &error, "throw");
        return;
    }
    if (!mxIsEmpty(plhs[0])) {
        /* An explicit query makes the count odd with name-value pairs. */
        correct_listing(plhs[0], nrhs % 2 != 0 && check_names(prhs[0]));
    }
}
