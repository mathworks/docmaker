/*
 * Interface to the generated alias-to-Unicode lookup table used by emoji.c.
 * buildfile.m generates its implementation in build/cmark-gfm/emoji_map.c
 * from ext/gemoji/db/emoji.json.
 *
 * Copyright 2026-2027 The MathWorks, Inc.
 */

#ifndef CMARK_GFM_EMOJI_MAP_H
#define CMARK_GFM_EMOJI_MAP_H
#include <stddef.h>
const char *cmark_gfm_emoji_lookup(const char *alias, size_t length);
#endif
