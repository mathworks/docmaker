/*
 * Windows directory listings and paths in stored case.
 *
 * listing = docmaker.dirutils("dir", ...) calls MATLAB's built-in dir
 * once and corrects folder and name. With no output, it sets ans.
 *
 * paths = docmaker.dirutils("path", paths) resolves a string array of
 * existing file and folder paths to absolute paths in the same shape.
 * Relative paths start at MATLAB's current folder.
 * The optional second output, verified, has one logical row per entry.
 * Its columns indicate verified basename and parent spelling, respectively.
 *
 * Both commands preserve paths through links and keep the supplied
 * spelling where lookup cannot recover it. Listings preserve metadata,
 * row order, and duplicates. Resolve each distinct listing folder once
 * and skip name lookups when the final query component contains * or ?.
 *
 * On Windows, keep junction names in ordinary drive or UNC paths.
 * Drive letters are uppercase. UNC server and share names are lowercase.
 *
 * Build with mex -outdir <path-to-+docmaker> -output dirutils
 * src/dirutils_mex.c src/dirutils_win_mex.c.
 *
 * Copyright 2027 The MathWorks, Inc.
 */

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include "dirutils_mex.h"

#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

enum { PATH_CAPACITY = 32768 };

typedef struct {
    WCHAR *input;
    WCHAR *stored;
    size_t length;
} CorrectedPath;

struct PathWorkspace {
    WCHAR *lookup;
    WCHAR *input;
    CorrectedPath previous;
};

/* Allocate lookup and result buffers together on first use. */
static WCHAR *lookup_buffer(PathWorkspace *state)
{
    if (state->lookup == NULL) {
        state->lookup = mxMalloc(2 * PATH_CAPACITY * sizeof(*state->lookup));
    }
    return state->lookup;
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

/* Format a drive or UNC path using its already identified root. */
static mxArray *ordinary_path(const WCHAR *path, size_t length, size_t root)
{
    if (root == 6) {
        mxArray *value = make_chars(path + 4, length - 4);
        mxChar *drive = mxGetChars(value);
        if (*drive >= L'a' && *drive <= L'z') {
            *drive -= L'a' - L'A';
        }
        return value;
    }
    const WCHAR *server = path + 8;
    int root_length = (int)(root - 8);
    int mapped = LCMapStringEx(LOCALE_NAME_INVARIANT, LCMAP_LOWERCASE,
        server, root_length, NULL, 0, NULL, NULL, 0);
    if (mapped == 0) {
        return NULL;
    }
    size_t suffix_length = length - root;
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
    memcpy(out + 2 + mapped, path + root, suffix_length * sizeof(*out));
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
    size_t root, bool *opened)
{
    HANDLE entry = CreateFileW(lookup, 0,
        FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL,
        OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, NULL);
    if (opened != NULL) {
        *opened = entry != INVALID_HANDLE_VALUE;
    }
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
static mxArray *correct_path(WCHAR *lookup, size_t length, WCHAR *stored,
    CorrectedPath *previous, bool require_entry, Spelling *proof)
{
    size_t root = root_end(lookup, length);
    if (root == 0) {
        return NULL;
    }
    size_t shared = 0;
    if (proof == NULL && previous->length != 0) {
        shared = common_prefix(lookup, length, previous->input, previous->length, 0);
        memcpy(lookup, previous->stored, shared * sizeof(*lookup));
    }
    bool opened;
    size_t start = stored_prefix(lookup, length, stored, root, require_entry ? &opened : NULL);
    if (require_entry && !opened) {
        return NULL;
    }
    if (proof != NULL) {
        *proof = (Spelling){true, true};
    }
    if (start == length) {
        return ordinary_path(lookup, length, root);
    }

    start = start > shared ? start : shared;
    memcpy(stored, lookup, start * sizeof(*stored));
    size_t used = start;
    bool same_width = true;
    while (start < length) {
        if (lookup[start] == L'\\') {
            if (used == PATH_CAPACITY - 1) {
                if (proof != NULL) {
                    *proof = (Spelling){0};
                }
                return ordinary_path(lookup, length, root);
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
        } else if (proof != NULL) {
            if (end == length) {
                proof->name = false;
            } else {
                proof->folder = false;
            }
        }
        if (name_length >= PATH_CAPACITY - used) {
            if (proof != NULL) {
                *proof = (Spelling){0};
            }
            return ordinary_path(lookup, length, root);
        }
        same_width &= name_length == end - start;
        memcpy(stored + used, name, name_length * sizeof(*stored));
        used += name_length;
        start = end;
    }
    stored[used] = L'\0';
    /* Equal component widths let input and stored prefixes share offsets. */
    if (proof == NULL && same_width) {
        if (previous->input == NULL) {
            previous->input = mxMalloc(PATH_CAPACITY * sizeof(*previous->input));
            previous->stored = mxMalloc(PATH_CAPACITY * sizeof(*previous->stored));
        }
        memcpy(previous->input + shared, lookup + shared, (length - shared) * sizeof(*lookup));
        memcpy(previous->stored, stored, length * sizeof(*stored));
        previous->length = length;
    }
    return ordinary_path(stored, used, root);
}

/* Recover the stored leaf spelling while preserving dot entries. */
static bool correct_name(mxArray *listing, mwIndex row, int field,
    WCHAR *lookup, size_t folder_length)
{
    const mxArray *value = mxGetFieldByNumber(listing, row, field);
    const mxChar *name = mxGetChars(value);
    size_t length = mxGetNumberOfElements(value);
    size_t start = folder_length + (lookup[folder_length - 1] != L'\\');
    if (length == 0 || length >= PATH_CAPACITY - start) {
        return false;
    }
    if (name[0] == L'.' && (length == 1 || (length == 2 && name[1] == L'.'))) {
        return true;
    }
    lookup[start - 1] = L'\\';
    memcpy(lookup + start, name, length * sizeof(*lookup));
    lookup[start + length] = L'\0';
    WIN32_FIND_DATAW found;
    HANDLE search = FindFirstFileW(lookup, &found);
    lookup[folder_length] = L'\0';
    if (search == INVALID_HANDLE_VALUE) {
        return false;
    }
    FindClose(search);
    size_t stored = wcslen(found.cFileName);
    if (stored != length || memcmp(name, found.cFileName, length * sizeof(*name)) != 0) {
        dirutils_replace_field(listing, row, field, make_chars(found.cFileName, stored));
    }
    return true;
}

/* Correct a common folder and, for a literal query, its listed names. */
void dirutils_correct_group(mxArray *listing, int folder_field, int name_field,
    const FolderRow *rows, size_t count, PathWorkspace *state, Spelling *proofs)
{
    WCHAR *lookup = lookup_buffer(state);
    size_t length = make_lookup_path(rows, lookup);
    if (length == 0) {
        return;
    }
    Spelling folder_proof = {0};
    mxArray *folder = correct_path(lookup, length, lookup + PATH_CAPACITY,
        &state->previous, false, proofs == NULL ? NULL : &folder_proof);
    if (name_field >= 0 || proofs != NULL) {
        bool folder_ok = folder != NULL && folder_proof.name && folder_proof.folder;
        for (size_t i = 0; i < count; ++i) {
            mwIndex row = rows[i].row;
            bool name_ok = name_field < 0 ||
                correct_name(listing, row, name_field, lookup, length);
            if (proofs != NULL) {
                proofs[row] = (Spelling){name_ok, folder_ok};
            }
        }
    }
    dirutils_replace_folder(listing, folder_field, rows, count, folder);
}

/* Create a workspace for one batch of paths. */
PathWorkspace *dirutils_create_path_workspace(void)
{
    return mxCalloc(1, sizeof(PathWorkspace));
}

/* Make an input absolute using Windows path rules before extended lookup. */
mxArray *dirutils_resolve_path(const mxArray *value, PathWorkspace *state,
    Spelling *proof)
{
    size_t length = mxGetNumberOfElements(value);
    if (length >= PATH_CAPACITY) {
        return NULL;
    }
    if (state->input == NULL) {
        state->input = mxMalloc(2 * PATH_CAPACITY * sizeof(*state->input));
    }
    WCHAR *input = state->input;
    WCHAR *absolute = input + PATH_CAPACITY;
    WCHAR *lookup = lookup_buffer(state);
    memcpy(input, mxGetChars(value), length * sizeof(*input));
    input[length] = L'\0';

    const WCHAR *path = input;
    bool device = length >= 4 && input[0] == L'\\' && input[1] == L'\\' &&
        (input[2] == L'?' || input[2] == L'.') && input[3] == L'\\';
    if (!device) {
        length = GetFullPathNameW(input, PATH_CAPACITY, absolute, NULL);
        if (length == 0 || length >= PATH_CAPACITY) {
            return NULL;
        }
        path = absolute;
    }
    FolderRow entry = {(const mxChar *)path, length, 0};
    length = make_lookup_path(&entry, lookup);
    size_t root = root_end(lookup, length);
    if (root == 0) {
        return NULL;
    }
    size_t minimum = lookup[5] == L':' ? root + 1 : root;
    if (length > minimum && lookup[length - 1] == L'\\') {
        do {
            --length;
        } while (length > minimum && lookup[length - 1] == L'\\');
        lookup[length] = L'\0';
        DWORD attributes = GetFileAttributesW(lookup);
        if (length > minimum && (attributes == INVALID_FILE_ATTRIBUTES ||
                (attributes & FILE_ATTRIBUTE_DIRECTORY) == 0)) {
            return NULL;
        }
    }
    return correct_path(lookup, length, lookup + PATH_CAPACITY, &state->previous,
        true, proof);
}

/* Release the path buffers and reusable spelling from this call. */
void dirutils_free_path_workspace(PathWorkspace *state)
{
    mxFree(state->previous.input);
    mxFree(state->previous.stored);
    mxFree(state->input);
    mxFree(state->lookup);
    mxFree(state);
}
