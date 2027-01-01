/*
 * Windows directory listings in stored case.
 *
 * listing = dircase(...) calls MATLAB's built-in dir once with the
 * supplied arguments and corrects the folder and name fields in the
 * returned struct. With no assigned output, the struct goes into ans.
 *
 * Preserve dir's row order, metadata, and duplicate rows. Resolve each
 * distinct folder spelling once, preserving paths through links. Skip name
 * lookups when the final query component contains * or ?. Keep the
 * supplied spelling wherever a lookup cannot recover it.
 *
 * On Windows, keep junction names in ordinary drive or UNC paths.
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

typedef struct {
    WCHAR *input;
    WCHAR *stored;
    size_t length;
} CorrectedPath;

/* Group equal folders and keep folders with a shared prefix adjacent. */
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

/* Find the end of the drive or UNC share in an extended lookup path. */
static size_t root_end(const WCHAR *path, size_t length)
{
    if (length >= 7 && path[5] == L':' && path[6] == L'\\') {
        return 6;
    }
    if (length >= 8 && _wcsnicmp(path + 4, L"UNC\\", 4) == 0) {
        const WCHAR *server_end = wcschr(path + 8, L'\\');
        if (server_end != NULL && server_end != path + 8 && server_end[1] != L'\0') {
            const WCHAR *share_end = wcschr(server_end + 1, L'\\');
            return share_end == NULL ? length : (size_t)(share_end - path);
        }
    }
    return 0;
}

/* Find the last complete component shared by two paths. */
static size_t common_prefix(const WCHAR *path, size_t length,
    const WCHAR *other, size_t other_length, size_t start)
{
    size_t shared = start;
    size_t i = start;
    while (i < length && i < other_length && path[i] == other[i]) {
        if (path[i++] == L'\\') {
            shared = i;
        }
    }
    if ((i == length && (i == other_length || other[i] == L'\\')) ||
            (i == other_length && path[i] == L'\\')) {
        shared = i;
    }
    return shared;
}

/* Confirm the exact spelling of the components shared with the target. */
static size_t stored_prefix(const WCHAR *lookup, size_t length, WCHAR *target,
    size_t root)
{
    HANDLE entry = CreateFileW(lookup, 0,
        FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
        OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, NULL);
    if (entry == INVALID_HANDLE_VALUE) {
        return root;
    }
    DWORD size = GetFinalPathNameByHandleW(entry, target, PATH_CAPACITY,
        FILE_NAME_NORMALIZED | VOLUME_NAME_DOS);
    CloseHandle(entry);
    if (size == 0 || size >= PATH_CAPACITY || root_end(target, size) != root ||
            CompareStringOrdinal(lookup + 4, (int)(root - 4),
                target + 4, (int)(root - 4), TRUE) != CSTR_EQUAL) {
        return root;
    }
    return common_prefix(lookup, length, target, size, root);
}

/* Correct the entries along the supplied route, including link names. */
static mxArray *correct_folder(WCHAR *lookup, size_t length, WCHAR *stored,
    CorrectedPath *previous)
{
    size_t root = root_end(lookup, length);
    if (root == 0) {
        return NULL;
    }
    size_t shared = 0;
    if (previous->length != 0) {
        shared = common_prefix(lookup, length, previous->input, previous->length, 0);
        memcpy(lookup, previous->stored, shared * sizeof(*lookup));
    }
    size_t start = stored_prefix(lookup, length, stored, root);
    if (start == length) {
        return ordinary_folder(lookup, length);
    }

    start = start > shared ? start : shared;
    memcpy(stored, lookup, start * sizeof(*stored));
    size_t used = start;
    bool same_width = true;
    while (start < length) {
        if (lookup[start] == L'\\') {
            if (used == PATH_CAPACITY - 1) {
                return ordinary_folder(lookup, length);
            }
            stored[used++] = lookup[start++];
            continue;
        }
        size_t end = start + wcscspn(lookup + start, L"\\");
        WCHAR separator = lookup[end];
        lookup[end] = L'\0';
        WIN32_FIND_DATAW found;
        HANDLE search = FindFirstFileW(lookup, &found);
        lookup[end] = separator;

        const WCHAR *name = lookup + start;
        size_t name_length = end - start;
        if (search != INVALID_HANDLE_VALUE) {
            FindClose(search);
            name = found.cFileName;
            name_length = wcslen(name);
        }
        if (name_length >= PATH_CAPACITY - used) {
            return ordinary_folder(lookup, length);
        }
        same_width &= name_length == end - start;
        memcpy(stored + used, name, name_length * sizeof(*stored));
        used += name_length;
        start = end;
    }
    stored[used] = L'\0';
    /* Equal component widths let input and stored prefixes share offsets. */
    if (same_width) {
        if (previous->input == NULL) {
            previous->input = mxMalloc(PATH_CAPACITY * sizeof(*previous->input));
            previous->stored = mxMalloc(PATH_CAPACITY * sizeof(*previous->stored));
        }
        memcpy(previous->input + shared, lookup + shared, (length - shared) * sizeof(*lookup));
        memcpy(previous->stored, stored, length * sizeof(*stored));
        previous->length = length;
    }
    return ordinary_folder(stored, used);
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
    CorrectedPath previous = {0};
    for (size_t start = 0; start < count;) {
        size_t end = start + 1;
        while (end < count && compare_folders(rows + start, rows + end) == 0) {
            ++end;
        }
        size_t length = make_lookup_path(rows + start, lookup);
        if (length != 0) {
            mxArray *folder = correct_folder(lookup, length, target, &previous);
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
    mxFree(previous.stored);
    mxFree(previous.input);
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
