/* Copyright 2026-2027 The MathWorks, Inc. */
#ifndef DOCMAKER_MATH_H
#define DOCMAKER_MATH_H

#include "cmark-gfm.h"

/* HTML rendering only; attach math separately before parsing. */
#define DOCMAKER_OPT_MATH_STRUCTURED (1 << 18)
#define DOCMAKER_OPT_MATH_ESCAPED (1 << 19)

/* Attach before feeding a parser. Registration alone does not enable math. */
cmark_syntax_extension *cmark_gfm_math_create_extension(void);
void cmark_gfm_math_extension_ensure_registered(void);
int cmark_gfm_math_attach(cmark_parser *parser);

/* Original code-fence details retained by transformed math nodes. */
int cmark_gfm_math_get_fenced(cmark_node *node, int *length, char *character,
    int *content_lines);

#endif
