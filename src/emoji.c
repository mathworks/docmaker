/*
 * cmark-gfm inline extension for expanding recognized emoji shortcodes.
 * This file handles shortcode parsing; emoji_map.c supplies the generated
 * alias-to-Unicode lookup table. The upstream cmark-gfm submodule is unmodified.
 *
 * Copyright 2026-2027 The MathWorks, Inc.
 */

#include <ctype.h>
#include <stddef.h>

#include <cmark-gfm-extension_api.h>
#include <chunk.h>
#include <parser.h>
#include <registry.h>

#include "emoji.h"
#include "emoji_map.h"

static int is_shortcode_char(unsigned char character)
{
    return isalnum(character) || character == '_' ||
        character == '+' || character == '-';
}

static cmark_node *match_emoji(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *parent, unsigned char character,
    cmark_inline_parser *inline_parser)
{
    cmark_chunk *chunk;
    const unsigned char *data;
    const char *replacement;
    cmark_node *node;
    size_t offset;
    size_t alias_end;
    size_t consumed;
    size_t i;
    int start_column;
    int start_line;

    (void)extension;
    (void)parent;

    if (character != ':') {
        return NULL;
    }

    chunk = cmark_inline_parser_get_chunk(inline_parser);
    offset = (size_t)cmark_inline_parser_get_offset(inline_parser);
    if (chunk == NULL || offset >= (size_t)chunk->len ||
            chunk->data[offset] != ':') {
        return NULL;
    }

    data = chunk->data + offset;
    i = 1;
    while (offset + i < (size_t)chunk->len &&
            is_shortcode_char(data[i])) {
        ++i;
    }
    if (i == 1 || offset + i >= (size_t)chunk->len || data[i] != ':') {
        return NULL;
    }

    alias_end = i;
    replacement = cmark_gfm_emoji_lookup((const char *)data + 1,
        alias_end - 1);
    if (replacement == NULL) {
        return NULL;
    }

    node = cmark_node_new_with_mem(CMARK_NODE_TEXT, parser->mem);
    if (node == NULL) {
        return NULL;
    }
    if (!cmark_node_set_literal(node, replacement)) {
        cmark_node_free(node);
        return NULL;
    }

    consumed = alias_end + 1;
    start_line = cmark_inline_parser_get_line(inline_parser);
    start_column = cmark_inline_parser_get_column(inline_parser);
    node->start_line = node->end_line = start_line;
    node->start_column = start_column;
    node->end_column = start_column + (int)consumed - 1;
    cmark_inline_parser_set_offset(inline_parser, (int)(offset + consumed));

    return node;
}

cmark_syntax_extension *cmark_gfm_emoji_create_extension(void)
{
    cmark_syntax_extension *extension;
    cmark_llist *special_chars = NULL;
    cmark_mem *mem = cmark_get_default_mem_allocator();

    extension = cmark_syntax_extension_new("emoji");
    if (extension == NULL) {
        return NULL;
    }

    special_chars = cmark_llist_append(mem, special_chars, (void *)':');
    if (special_chars == NULL) {
        cmark_syntax_extension_free(mem, extension);
        return NULL;
    }

    cmark_syntax_extension_set_match_inline_func(extension, match_emoji);
    cmark_syntax_extension_set_special_inline_chars(extension, special_chars);
    return extension;
}

static int register_emoji_extension(cmark_plugin *plugin)
{
    cmark_syntax_extension *extension = cmark_gfm_emoji_create_extension();

    if (extension == NULL) {
        return 0;
    }
    return cmark_plugin_register_syntax_extension(plugin, extension);
}

void cmark_gfm_emoji_extension_ensure_registered(void)
{
    static int registered = 0;

    if (!registered) {
        cmark_register_plugin(register_emoji_extension);
        registered = 1;
    }
}
