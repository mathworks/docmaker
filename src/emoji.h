/*
 * Internal interface for DocMaker's cmark-gfm emoji extension.
 * The factory creates the extension; the registration hook is called by the
 * MEX gateway. Alias lookup is provided separately by emoji_map.h.
 *
 * Copyright 2026-2027 The MathWorks, Inc.
 */

#ifndef DOCMAKER_EMOJI_H
#define DOCMAKER_EMOJI_H

#include "cmark-gfm.h"

cmark_syntax_extension *cmark_gfm_emoji_create_extension(void);
void cmark_gfm_emoji_extension_ensure_registered(void);

#endif
