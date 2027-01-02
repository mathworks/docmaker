/* Copyright 2027 The MathWorks, Inc. */
#ifndef DOCMAKER_FOOTNOTE_OPTIONS_H
#define DOCMAKER_FOOTNOTE_OPTIONS_H

#include "cmark-gfm.h"

/* Recognize footnotes in the math fallback; resolve them in the main tree. */
#define DOCMAKER_OPT_DEFER_FOOTNOTES (1 << 20)

void docmaker_process_footnotes(cmark_parser *parser);

#endif
