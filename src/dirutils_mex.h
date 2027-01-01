/*
 * Interface between the MATLAB entry point and platform implementations.
 *
 * Copyright 2027 The MathWorks, Inc.
 */

#ifndef DIRUTILS_MEX_H
#define DIRUTILS_MEX_H

#include "mex.h"
#include <stdbool.h>

typedef struct PathWorkspace PathWorkspace;

typedef struct {
    bool name;
    bool folder;
} Spelling;

typedef struct {
    const mxChar *text;
    size_t length;
    mwIndex row;
} FolderRow;

PathWorkspace *dirutils_create_path_workspace(void);
void dirutils_free_path_workspace(PathWorkspace *state);
mxArray *dirutils_resolve_path(const mxArray *value, PathWorkspace *state,
    Spelling *proof);
void dirutils_correct_group(mxArray *listing, int folder_field, int name_field,
    const FolderRow *rows, size_t count, PathWorkspace *state, Spelling *proofs);
void dirutils_replace_field(mxArray *listing, mwIndex row, int field, mxArray *value);
void dirutils_replace_folder(mxArray *listing, int field,
    const FolderRow *rows, size_t count, mxArray *value);

#endif
