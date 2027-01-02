/*
 * POSIX directory listings and paths in stored case.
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
 * and skip name lookups when the final query component contains *.
 *
 * On POSIX, scan parent directories for exact spellings and use
 * filesystem identity to resolve unambiguous aliases. Check sibling
 * names together in a single scan.
 *
 * Build with mex -outdir <path-to-+docmaker> -output dirutils
 * src/dirutils_mex.c src/dirutils_posix_mex.c.
 *
 * Copyright 2027 The MathWorks, Inc.
 */

#ifndef _XOPEN_SOURCE
#define _XOPEN_SOURCE 700
#endif

#include "dirutils_mex.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>

typedef struct {
    dev_t device;
    ino_t inode;
    const char *name;
} EntryIdentity;

typedef struct {
    char *input;
    char *stored;
    mwIndex row;
    bool exact;
    bool has_identity;
    EntryIdentity identity;
} NameQuery;

/* Order requested names for bytewise matching against directory entries. */
static int compare_names(const void *left, const void *right)
{
    const NameQuery *a = left;
    const NameQuery *b = right;
    return strcmp(a->input, b->input);
}

/* Order device and inode pairs for identity lookups. */
static int compare_identities(const void *left, const void *right)
{
    const EntryIdentity *a = left;
    const EntryIdentity *b = right;
    if (a->device != b->device) {
        return a->device < b->device ? -1 : 1;
    }
    return (a->inode > b->inode) - (a->inode < b->inode);
}

/* Read the identity of the directory entry itself, including for links. */
static bool entry_identity(int parent, const char *name, EntryIdentity *entry)
{
    struct stat info;
    if (fstatat(parent, name, &info, AT_SYMLINK_NOFOLLOW) != 0) {
        return false;
    }
    *entry = (EntryIdentity){info.st_dev, info.st_ino, name};
    return true;
}

/* Recover unmatched names from a complete listing with unique identities. */
static void resolve_aliases(int parent, NameQuery *queries, size_t count,
    const char *names, size_t length, size_t entries)
{
    bool has_alias = false;
    for (size_t i = 0; i < count; ++i) {
        NameQuery *query = queries + i;
        query->has_identity = !query->exact &&
            entry_identity(parent, query->input, &query->identity);
        has_alias |= query->has_identity;
    }
    if (!has_alias || entries == 0) {
        return;
    }

    EntryIdentity *index = mxMalloc(entries * sizeof(*index));
    size_t used = 0;
    for (const char *name = names; name < names + length; name += strlen(name) + 1) {
        if (entry_identity(parent, name, index + used)) {
            ++used;
        } else {
            mxFree(index);
            return;
        }
    }
    qsort(index, used, sizeof(*index), compare_identities);
    for (size_t i = 0; i < count; ++i) {
        NameQuery *query = queries + i;
        if (!query->has_identity) {
            continue;
        }
        const EntryIdentity *match = bsearch(&query->identity, index, used,
            sizeof(*index), compare_identities);
        if (match == NULL ||
                (match > index && compare_identities(match, match - 1) == 0) ||
                (match + 1 < index + used && compare_identities(match, match + 1) == 0)) {
            continue;
        }
        size_t bytes = strlen(match->name) + 1;
        query->stored = mxMalloc(bytes);
        memcpy(query->stored, match->name, bytes);
    }
    mxFree(index);
}

/* Recognize dot entries so they never participate in identity matching. */
static bool is_dot(const char *name)
{
    return name[0] == '.' && (name[1] == '\0' || (name[1] == '.' && name[2] == '\0'));
}

/* Scan one parent, stopping early when every requested name is exact. */
static void resolve_names(const char *parent, NameQuery *queries, size_t count)
{
    if (count == 0) {
        return;
    }
    DIR *directory = opendir(parent);
    if (directory == NULL) {
        return;
    }
    qsort(queries, count, sizeof(*queries), compare_names);
    size_t capacity = 1024;
    char *names = mxMalloc(capacity);
    size_t length = 0;
    size_t entries = 0;
    size_t unmatched = count;
    while (unmatched != 0) {
        errno = 0;
        struct dirent *entry = readdir(directory);
        if (entry == NULL) {
            if (errno == 0) {
                int fd = dirfd(directory);
                if (fd != -1) {
                    resolve_aliases(fd, queries, count, names, length, entries);
                }
            }
            break;
        }
        if (is_dot(entry->d_name)) {
            continue;
        }
        NameQuery key = {.input = entry->d_name};
        NameQuery *match = bsearch(&key, queries, count, sizeof(*queries), compare_names);
        if (match != NULL) {
            while (match > queries && compare_names(match - 1, &key) == 0) {
                --match;
            }
            for (; match < queries + count && compare_names(match, &key) == 0; ++match) {
                if (!match->exact) {
                    match->exact = true;
                    --unmatched;
                }
            }
        }
        if (unmatched != 0) {
            size_t bytes = strlen(entry->d_name) + 1;
            if (bytes > capacity - length) {
                capacity += capacity + bytes;
                names = mxRealloc(names, capacity);
            }
            memcpy(names + length, entry->d_name, bytes);
            length += bytes;
            ++entries;
        }
    }
    mxFree(names);
    closedir(directory);
}

/* Decode valid UTF-8 into a MATLAB char row without locale conversion. */
static mxArray *utf8_chars(const char *text)
{
    mwSize shape[] = {1, strlen(text)};
    mxArray *value = mxCreateCharArray(2, shape);
    mxChar *out = mxGetChars(value);
    mwSize used = 0;
    const unsigned char *in = (const unsigned char *)text;
    while (*in != '\0') {
        uint32_t code = *in++;
        if (code < 0x80) {
            out[used++] = (mxChar)code;
            continue;
        }
        if (code < 0xc2 || code > 0xf4) {
            goto invalid;
        }
        unsigned extra = code < 0xe0 ? 1 : (code < 0xf0 ? 2 : 3);
        uint32_t minimum = extra == 1 ? 0x80 : (extra == 2 ? 0x800 : 0x10000);
        code &= (1u << (6 - extra)) - 1;
        for (unsigned i = 0; i < extra; ++i) {
            if ((*in & 0xc0) != 0x80) {
                goto invalid;
            }
            code = (code << 6) | (*in++ & 0x3f);
        }
        if (code < minimum || code > 0x10ffff || (code >= 0xd800 && code <= 0xdfff)) {
            goto invalid;
        }
        if (code > 0xffff) {
            code -= 0x10000;
            out[used++] = (mxChar)(0xd800 + (code >> 10));
            code = 0xdc00 + (code & 0x3ff);
        }
        out[used++] = (mxChar)code;
    }
    mxSetN(value, used);
    return value;

invalid:
    mxDestroyArray(value);
    return NULL;
}

/* Recover component spellings along the supplied absolute path. */
static mxArray *correct_path(char *path, Spelling *proof)
{
    if (proof != NULL) {
        *proof = (Spelling){true, true};
    }
    size_t capacity = strlen(path) + 1;
    char *out = mxMalloc(capacity);
    size_t used = 0;
    for (char *start = path; *start != '\0';) {
        size_t separators = strspn(start, "/");
        char *component = start + separators;
        char *end = component + strcspn(component, "/");
        char separator = *end;
        *end = '\0';

        NameQuery query = {.input = component};
        size_t parent_length = used + separators;
        size_t needed = parent_length + 1;
        if (needed > capacity) {
            capacity += needed;
            out = mxRealloc(out, capacity);
        }
        memcpy(out + used, start, separators);
        out[parent_length] = '\0';
        if (component != end && !is_dot(component)) {
            resolve_names(out, &query, 1);
            if (proof != NULL && !query.exact && query.stored == NULL) {
                if (separator == '\0') {
                    proof->name = false;
                } else {
                    proof->folder = false;
                }
            }
        }
        const char *name = query.stored == NULL ? component : query.stored;
        size_t length = strlen(name);
        needed = parent_length + length + 1;
        if (needed > capacity) {
            capacity += needed;
            out = mxRealloc(out, capacity);
        }
        memcpy(out + parent_length, name, length);
        used = parent_length + length;
        mxFree(query.stored);
        *end = separator;
        start = end;
    }
    out[used] = '\0';
    mxArray *value = NULL;
    if (strcmp(out, path) != 0) {
        value = utf8_chars(out);
        if (value == NULL && proof != NULL) {
            *proof = (Spelling){0};
        }
    }
    mxFree(out);
    return value;
}

/* Scan once for the requested names of this group of siblings. */
static void correct_names(mxArray *listing, int field, const char *parent,
    const FolderRow *rows, size_t count, Spelling *proofs)
{
    NameQuery *queries = mxMalloc(count * sizeof(*queries));
    size_t used = 0;
    for (size_t i = 0; i < count; ++i) {
        char *name = mxArrayToUTF8String(mxGetFieldByNumber(listing, rows[i].row, field));
        if (name == NULL || name[0] == '\0' || is_dot(name)) {
            if (proofs != NULL) {
                proofs[rows[i].row].name = name != NULL && is_dot(name);
            }
            mxFree(name);
            continue;
        }
        queries[used++] = (NameQuery){.input = name, .row = rows[i].row};
    }
    resolve_names(parent, queries, used);
    for (size_t i = 0; i < used; ++i) {
        NameQuery *query = queries + i;
        bool verified = query->exact;
        if (query->stored != NULL) {
            mxArray *name = utf8_chars(query->stored);
            if (name != NULL) {
                dirutils_replace_field(listing, query->row, field, name);
                verified = true;
            }
        }
        if (proofs != NULL) {
            proofs[query->row].name = verified;
        }
        mxFree(query->stored);
        mxFree(query->input);
    }
    mxFree(queries);
}

/* Correct a common folder and, for a literal query, its listed names. */
void dirutils_correct_group(mxArray *listing, int folder_field, int name_field,
    const FolderRow *rows, size_t count, PathWorkspace *state, Spelling *proofs)
{
    (void)state;
    const mxArray *value = mxGetFieldByNumber(listing, rows->row, folder_field);
    char *path = mxArrayToUTF8String(value);
    if (path != NULL && path[0] == '/') {
        Spelling folder_proof;
        mxArray *folder = correct_path(path, proofs == NULL ? NULL : &folder_proof);
        if (proofs != NULL) {
            for (size_t i = 0; i < count; ++i) {
                proofs[rows[i].row].folder = folder_proof.name && folder_proof.folder;
            }
        }
        if (name_field >= 0) {
            correct_names(listing, name_field, path, rows, count, proofs);
        }
        dirutils_replace_folder(listing, folder_field, rows, count, folder);
    }
    mxFree(path);
}

struct PathWorkspace {
    char *cwd;
    size_t cwd_length;
};

/* Create a workspace for one batch of paths. */
PathWorkspace *dirutils_create_path_workspace(void)
{
    return mxCalloc(1, sizeof(PathWorkspace));
}

/* Read MATLAB's current folder once for a batch containing relative paths. */
static void load_current_folder(PathWorkspace *state)
{
    mxArray *folder;
    if (mexCallMATLAB(1, &folder, 0, NULL, "pwd") != 0) {
        mexErrMsgIdAndTxt("docmaker:OperationFailed", "Cannot get the current folder.");
    }
    state->cwd = mxArrayToUTF8String(folder);
    mxDestroyArray(folder);
    if (state->cwd == NULL || state->cwd[0] != '/') {
        mexErrMsgIdAndTxt("docmaker:OperationFailed", "Cannot get the current folder.");
    }
    state->cwd_length = strlen(state->cwd);
}

/* Normalize an existing path, resolving a link only when .. leaves it. */
static char *normalize_path(const char *path)
{
    size_t length = strlen(path);
    if (path[length - 1] != '/' && strstr(path, "/.") == NULL &&
            strstr(path + 1, "//") == NULL) {
        return NULL;
    }
    size_t root = path[1] == '/' && path[2] != '/' ? 2 : 1;
    char *out = mxMalloc(length + 1);
    memcpy(out, path, root);
    size_t used = root;
    const char *start = path + root;
    while (*start != '\0') {
        start += strspn(start, "/");
        size_t width = strcspn(start, "/");
        if (width == 0) {
            break;
        }
        if (width == 2 && start[0] == '.' && start[1] == '.') {
            if (used > root) {
                out[used] = '\0';
                struct stat info;
                if (lstat(out, &info) != 0) {
                    mxFree(out);
                    return NULL;
                }
                if (S_ISLNK(info.st_mode)) {
                    char *target = realpath(out, NULL);
                    if (target == NULL) {
                        mxFree(out);
                        return NULL;
                    }
                    used = strlen(target);
                    out = mxRealloc(out, used + strlen(start + width) + 1);
                    memcpy(out, target, used);
                    free(target);
                    root = used >= 2 && out[1] == '/' ? 2 : 1;
                }
                while (used > root && out[used - 1] != '/') {
                    --used;
                }
                if (used > root) {
                    --used;
                }
            }
        } else if (width != 1 || start[0] != '.') {
            if (used > root) {
                out[used++] = '/';
            }
            memcpy(out + used, start, width);
            used += width;
        }
        start += width;
    }
    out[used] = '\0';
    return out;
}

/* Check the path as a literal and keep each link in its supplied route. */
mxArray *dirutils_resolve_path(const mxArray *value, PathWorkspace *state,
    Spelling *proof)
{
    char *path = mxArrayToUTF8String(value);
    if (path == NULL) {
        return NULL;
    }
    if (path[0] != '/') {
        if (state->cwd == NULL) {
            load_current_folder(state);
        }
        size_t offset = state->cwd_length;
        bool separator = state->cwd[offset - 1] != '/';
        size_t length = strlen(path) + 1;
        char *absolute = mxMalloc(offset + separator + length);
        memcpy(absolute, state->cwd, offset);
        if (separator) {
            absolute[offset++] = '/';
        }
        memcpy(absolute + offset, path, length);
        mxFree(path);
        path = absolute;
    }

    struct stat info;
    mxArray *resolved = NULL;
    if (stat(path, &info) == 0) {
        char *normalized = normalize_path(path);
        if (normalized != NULL) {
            mxFree(path);
            path = normalized;
        }
        resolved = correct_path(path, proof);
        if (resolved == NULL) {
            resolved = utf8_chars(path);
        }
    }
    mxFree(path);
    return resolved;
}

/* Release the workspace and its cached current folder. */
void dirutils_free_path_workspace(PathWorkspace *state)
{
    mxFree(state->cwd);
    mxFree(state);
}
