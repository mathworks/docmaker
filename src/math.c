/*
 * Native dollar, backtick, and fenced math for DocMaker's cmark integration.
 * The upstream submodule remains unmodified. Code nodes provide literal,
 * leaf storage; extension renderers emit math as escaped text, not code.
 *
 * Copyright 2026-2027 The MathWorks, Inc.
 */
#include <string.h>

#include <cmark-gfm-extension_api.h>
#include <cmark_ctype.h>
#include <chunk.h>
#include <html.h>
#include <houdini.h>
#include <inlines.h>
#include <parser.h>
#include <registry.h>
#include <render.h>
#include <syntax_extension.h>
#include <table.h>
#include <utf8.h>

#include "math.h"
#include "footnote_options.h"

typedef enum { MATH_SOURCE, ESCAPED_DOLLAR, DOLLAR_BLOCK, PARAGRAPH_SOURCE } math_kind;

typedef struct {
    math_kind kind;

    /* Rendered MATH_SOURCE nodes; DOLLAR_BLOCK also tracks the body range. */
    int display;
    int body_offset;
    int body_length;

    /* Original fenced-code metadata, retained before replacing math fences. */
    int fence_length;
    char fence_character;
    int fence_content_lines;

    /* Untrimmed input for DOLLAR_BLOCK and PARAGRAPH_SOURCE. */
    cmark_strbuf source;

    /* DOLLAR_BLOCK validation and Markdown fallback context. */
    int closed;
    int nonblank;
    int interrupted_paragraph;
    size_t references_before;

    /* PARAGRAPH_SOURCE capture and mapping, also used for table source. */
    int first_line;
    int last_line;
    int mapped_scan;
    int mapped_parsed_line;
    int mapped_source_line;
} math_data;

typedef struct {
    cmark_map *references;
    size_t seeded;
    int imported_reference_count;
    size_t boundary;
} fallback_context;

static cmark_syntax_extension *create_extension(int blocks);

/* Node-data destructor: release the captured source and its metadata together. */
static void free_data(cmark_mem *mem, void *pointer)
{
    math_data *data = (math_data *)pointer;
    cmark_strbuf_free(&data->source);
    mem->free(data);
}

/* Allocate zeroed metadata and transfer its ownership to the node. */
static math_data *set_data(cmark_node *node, cmark_mem *mem, math_kind kind)
{
    math_data *data = (math_data *)mem->calloc(1, sizeof(*data));
    data->kind = kind;
    cmark_strbuf_init(mem, &data->source, 0);
    cmark_node_set_user_data(node, data);
    cmark_node_set_user_data_free_func(node, free_data);
    return data;
}

/* An odd-length backslash run immediately before offset escapes the dollar. */
static int escaped(const unsigned char *source, int offset)
{
    int count = 0;
    while (offset > 0 && source[--offset] == '\\') {
        ++count;
    }
    return count % 2;
}

/* Count the consecutive dollars starting at offset, bounded by length. */
static int dollar_width(const unsigned char *source, int offset, int length)
{
    int end = offset;
    while (end < length && source[end] == '$') {
        ++end;
    }
    return end - offset;
}

/* Test the UTF-8 codepoint at offset using cmark's Unicode whitespace rules. */
static int space_at(const unsigned char *source, int length, int offset)
{
    int32_t codepoint;
    return offset < length &&
        cmark_utf8proc_iterate(source + offset, length - offset, &codepoint) > 0 &&
        cmark_utf8proc_is_space(codepoint);
}

/* Locate the preceding UTF-8 codepoint before applying the whitespace test. */
static int space_before(const unsigned char *source, int length, int offset)
{
    int previous = offset - 1;
    while (previous > 0 && (source[previous] & 0xc0) == 0x80) {
        --previous;
    }
    return previous >= 0 && space_at(source, length, previous);
}

/* Test [first, last) for non-whitespace; malformed UTF-8 counts as content. */
static int has_content(const unsigned char *source, int first, int last)
{
    int i = first;
    while (i < last) {
        int32_t codepoint;
        int width = cmark_utf8proc_iterate(source + i, last - i, &codepoint);
        if (width <= 0 || !cmark_utf8proc_is_space(codepoint)) {
            return 1;
        }
        i += width;
    }
    return 0;
}

/* Whether the newline at offset is followed by a whitespace-only line. */
static int blank_line_boundary(const unsigned char *source, int length, int offset)
{
    int next = offset + 1;
    if (source[offset] != '\n') {
        return 0;
    }
    while (next < length &&
            (source[next] == ' ' || source[next] == '\t' || source[next] == '\r')) {
        ++next;
    }
    return next < length && source[next] == '\n';
}

/* A single enclosing backtick pair shields dollars and relaxes the ordinary
 * inline boundaries. Additional backticks remain part of the formula.
 * Return the offset after the closer, 0 for no match, or -1 for empty inline
 * contents (which must not fall back to ordinary dollar math). */
static int find_backtick_math_end(const unsigned char *source, int length,
    int offset, int width)
{
    int first = offset + width + 1;
    int i;
    if (source[offset + width] != '`') {
        return 0;
    }
    for (i = first; i + width < length; ++i) {
        if (blank_line_boundary(source, length, i)) {
            break;
        }
        if (source[i] == '`' && source[i + 1] == '$' &&
                dollar_width(source, i + 1, length) == width) {
            /* GitLab's inline form needs contents, including whitespace. */
            return width == 1 && i == first ? -1 : i + width + 1;
        }
    }
    return 0;
}

/* Find a closer satisfying the whitespace and digit rules without crossing a
 * blank line. Return the offset after it, or 0 on the first invalid closer. */
static int find_dollar_math_end(const unsigned char *source, int length,
    int offset, int width)
{
    int i, run;
    for (i = offset + width; i < length; ++i) {
        if (blank_line_boundary(source, length, i)) {
            break;
        }
        if (source[i] != '$' || escaped(source, i)) {
            continue;
        }
        run = dollar_width(source, i, length);
        if (run == width) {
            if (has_content(source, offset + width, i) &&
                    (width == 2 || (!space_before(source, length, i) &&
                     (i + width == length || !cmark_isdigit(source[i + width]))))) {
                return i + width;
            }
            return 0;
        }
        i += run - 1;
    }
    return 0;
}

/* Copy source into an extension-marked CODE leaf, preventing Markdown parsing.
 * The body range excludes outer dollars; callers adjust it for other forms. */
static cmark_node *literal_node(cmark_syntax_extension *extension,
    cmark_parser *parser, const unsigned char *source, int length,
    math_kind kind, int delimiter_width)
{
    cmark_node *node = cmark_node_new_with_mem(CMARK_NODE_CODE, parser->mem);
    cmark_strbuf buffer = CMARK_BUF_INIT(parser->mem);
    cmark_strbuf_put(&buffer, source, length);
    cmark_node_set_literal(node, (const char *)buffer.ptr);
    cmark_strbuf_free(&buffer);
    cmark_node_set_syntax_extension(node, extension);
    {
        math_data *data = set_data(node, parser->mem, kind);
        data->display = delimiter_width == 2;
        data->body_offset = delimiter_width;
        data->body_length = length - 2 * delimiter_width;
    }
    return node;
}

/* Map a parsed offset back to the paragraph's source before indentation trim. */
static int paragraph_source_offset(cmark_chunk *chunk, math_data *paragraph, int offset)
{
    cmark_strbuf *source = &paragraph->source;
    int i, parsed_start, original_start, parsed_indent, original_indent;
    if (offset < paragraph->mapped_scan) {
        paragraph->mapped_scan = 0;
        paragraph->mapped_parsed_line = 0;
        paragraph->mapped_source_line = 0;
    }
    parsed_start = paragraph->mapped_parsed_line;
    original_start = paragraph->mapped_source_line;
    /* Inline offsets advance monotonically; retain the line lookup cursor. */
    for (i = paragraph->mapped_scan; i < offset; ++i) {
        if (chunk->data[i] == '\n') {
            parsed_start = i + 1;
            while (original_start < source->size && source->ptr[original_start] != '\n') {
                ++original_start;
            }
            ++original_start;
        }
    }
    paragraph->mapped_scan = offset;
    paragraph->mapped_parsed_line = parsed_start;
    paragraph->mapped_source_line = original_start;
    parsed_indent = parsed_start;
    original_indent = original_start;
    while (parsed_indent < chunk->len &&
            (chunk->data[parsed_indent] == ' ' || chunk->data[parsed_indent] == '\t')) {
        ++parsed_indent;
    }
    while (original_indent < source->size &&
            (source->ptr[original_indent] == ' ' || source->ptr[original_indent] == '\t')) {
        ++original_indent;
    }
    return original_start + offset - parsed_start +
        (original_indent - original_start) - (parsed_indent - parsed_start);
}

/* Table cells are trimmed and \| is unescaped before inline parsing. Use
 * cmark's cell positions to recover source without parsing table syntax.
 * On success, return 1 and a borrowed source range; on failure, leave outputs
 * untouched so the caller can use the inline chunk instead. */
static int table_source(cmark_node *cell, cmark_chunk *chunk, int offset, int end,
    const unsigned char **source, int *length)
{
    cmark_node *row = cmark_node_parent(cell);
    cmark_node *table = row ? cmark_node_parent(row) : NULL;
    math_data *data;
    int line, start = 0, limit, position, parsed, first = -1, last = -1;
    if (!table || table->type != CMARK_NODE_TABLE ||
            table->user_data_free_func != free_data) {
        return 0;
    }
    data = (math_data *)cmark_node_get_user_data(table);
    line = cell->start_line - data->first_line;
    if (line < 0) {
        return 0;
    }
    while (line-- > 0) {
        while (start < data->source.size && data->source.ptr[start] != '\n') {
            ++start;
        }
        ++start;
    }
    limit = start + cell->end_column - table->start_column + 1;
    start += cell->start_column - table->start_column;
    if (start < 0 || limit > data->source.size || start > limit) {
        return 0;
    }
    while (start < limit && cmark_isspace(data->source.ptr[start])) {
        ++start;
    }
    position = start;
    for (parsed = 0; parsed <= end; ++parsed) {
        if (parsed == offset) {
            first = position;
        }
        if (parsed == end) {
            last = position;
            break;
        }
        if (position + 1 < limit && data->source.ptr[position] == '\\' &&
                data->source.ptr[position + 1] == '|') {
            ++position;
        }
        if (position >= limit || data->source.ptr[position] != chunk->data[parsed]) {
            return 0;
        }
        ++position;
    }
    if (first < 0 || last < first) {
        return 0;
    }
    *source = data->source.ptr + first;
    *length = last - first;
    return 1;
}

/* Recover the untrimmed formula after matching against cmark's inline chunk. */
static cmark_node *inline_math_node(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *parent, cmark_chunk *chunk,
    int offset, int end, int width, int backtick)
{
    math_data *paragraph = parent->user_data_free_func == free_data ?
        (math_data *)cmark_node_get_user_data(parent) : NULL;
    const unsigned char *source = chunk->data + offset;
    int length = end - offset;
    cmark_node *node;
    if (paragraph && paragraph->kind == PARAGRAPH_SOURCE) {
        int source_start = paragraph_source_offset(chunk, paragraph, offset);
        int source_end = paragraph_source_offset(chunk, paragraph, end);
        source = paragraph->source.ptr + source_start;
        length = source_end - source_start;
    } else {
        table_source(parent, chunk, offset, end, &source, &length);
    }
    node = literal_node(extension, parser, source, length, MATH_SOURCE, width);
    if (backtick) {
        math_data *data = (math_data *)cmark_node_get_user_data(node);
        ++data->body_offset;
        data->body_length -= 2;
    }
    return node;
}

/* Inline hook: consume an escaped dollar or complete formula and advance the
 * parser past it. Return NULL without consuming input when recognition fails. */
static cmark_node *match_inline(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *parent, unsigned char character,
    cmark_inline_parser *inline_parser)
{
    cmark_chunk *chunk;
    const unsigned char *source;
    cmark_node *node;
    int offset, width, end, backtick;

    if (character != '$') {
        return NULL;
    }
    chunk = cmark_inline_parser_get_chunk(inline_parser);
    source = chunk->data;
    offset = cmark_inline_parser_get_offset(inline_parser);
    if (escaped(source, offset)) {
        /* The parser's punctuation hook leaves this backslash as text. */
        cmark_node_unput(parent, 1);
        node = literal_node(extension, parser, source + offset, 1,
            ESCAPED_DOLLAR, 0);
        end = offset + 1;
    } else {
        width = dollar_width(source, offset, chunk->len);
        if (width > 2 || (offset > 0 && source[offset - 1] == '$') ||
                offset + width >= chunk->len ||
                (width == 1 && space_at(source, chunk->len, offset + width))) {
            return NULL;
        }
        end = find_backtick_math_end(source, chunk->len, offset, width);
        if (end < 0) {
            return NULL;
        }
        backtick = end != 0;
        if (!end) {
            end = find_dollar_math_end(source, chunk->len, offset, width);
        }
        if (!end) {
            return NULL;
        }
        node = inline_math_node(extension, parser, parent, chunk,
            offset, end, width, backtick);
    }
    node->start_line = node->end_line =
        cmark_inline_parser_get_line(inline_parser);
    node->start_column = cmark_inline_parser_get_column(inline_parser);
    node->end_column = node->start_column + end - offset - 1;
    cmark_inline_parser_set_offset(inline_parser, end);
    return node;
}

/* Recognize exactly two dollars surrounded only by whitespace on this line. */
static int dollar_line(const unsigned char *source, int offset, int length)
{
    while (offset < length && (source[offset] == ' ' || source[offset] == '\t')) {
        ++offset;
    }
    if (offset + 2 > length || source[offset] != '$' || source[offset + 1] != '$') {
        return 0;
    }
    offset += 2;
    while (offset < length && cmark_isspace(source[offset])) {
        ++offset;
    }
    return offset == length;
}

/* Block-opening hook: capture paragraph/table source on continuation lines,
 * or open a provisional $$ block that shields its contents from Markdown.
 * Fallback parsers capture source but do not open further dollar blocks. */
static cmark_node *open_block(cmark_syntax_extension *extension, int indented,
    cmark_parser *parser, cmark_node *parent, unsigned char *input, int length)
{
    cmark_node *node;
    math_data *data;
    int offset = cmark_parser_get_offset(parser);
    int interrupted = cmark_node_get_type(parent) == CMARK_NODE_PARAGRAPH;
    if (indented || cmark_syntax_extension_get_private(extension) ||
            !dollar_line(input, offset, length)) {
        /* Preserve continuation indentation only for paragraphs containing $. */
        if (interrupted && (!parent->user_data || parent->user_data_free_func == free_data) &&
                (cmark_node_get_user_data(parent) ||
                memchr(parent->content.ptr, '$', parent->content.size) ||
                memchr(input + offset, '$', length - offset))) {
            data = (math_data *)cmark_node_get_user_data(parent);
            if (!data) {
                data = set_data(parent, parser->mem, PARAGRAPH_SOURCE);
                data->first_line = parent->start_line;
                cmark_strbuf_put(&data->source, parent->content.ptr, parent->content.size);
            }
            if (data->kind == PARAGRAPH_SOURCE && data->last_line != parser->line_number) {
                cmark_strbuf_put(&data->source, input + offset, length - offset);
                data->last_line = parser->line_number;
            }
        }
        if (parent->type == CMARK_NODE_TABLE &&
                (!parent->user_data || parent->user_data_free_func == free_data) &&
                (parent->user_data || memchr(input + offset, '$', length - offset))) {
            data = (math_data *)cmark_node_get_user_data(parent);
            if (!data) {
                data = set_data(parent, parser->mem, PARAGRAPH_SOURCE);
                data->first_line = parser->line_number;
            }
            if (data->last_line != parser->line_number) {
                int first = cmark_parser_get_first_nonspace(parser);
                cmark_strbuf_put(&data->source, input + first, length - first);
                data->last_line = parser->line_number;
            }
        }
        return NULL;
    }
    /* A code-block container prevents ordinary block parsing until closed. */
    node = cmark_parser_add_child(parser, parent, CMARK_NODE_CODE_BLOCK,
        cmark_parser_get_first_nonspace_column(parser) + 1);
    cmark_node_set_syntax_extension(node, extension);
    data = set_data(node, parser->mem, DOLLAR_BLOCK);
    data->display = 1;
    data->body_offset = cmark_parser_get_first_nonspace(parser) - offset + 2;
    data->interrupted_paragraph = interrupted;
    data->references_before = parser->refmap->size;
    cmark_strbuf_put(&data->source, input + offset, length - offset);
    cmark_parser_advance_offset(parser, (const char *)input, length - offset, 0);
    return node;
}

/* Continue a provisional $$ block through its closing delimiter. Blank lines
 * end the candidate; postprocessing decides whether to keep or reparse it. */
static int match_block(cmark_syntax_extension *extension, cmark_parser *parser,
    unsigned char *input, int length, cmark_node *node)
{
    math_data *data = (math_data *)cmark_node_get_user_data(node);
    int offset = cmark_parser_get_offset(parser);
    (void)extension;
    if (data->closed || cmark_parser_is_blank(parser)) {
        return 0;
    }
    if (dollar_line(input, offset, length)) {
        data->body_length = data->source.size +
            cmark_parser_get_first_nonspace(parser) - offset - data->body_offset;
        data->closed = 1;
    } else if (has_content(input, offset, length)) {
        data->nonblank = 1;
    }
    cmark_strbuf_put(&data->source, input + offset, length - offset);
    /* Save the untrimmed source ourselves; do not add it to code contents. */
    cmark_parser_advance_offset(parser, (const char *)input, length - offset, 0);
    return 1;
}

/* Emit literal math or delimiter-free structured spans. Preserve escaped prose
 * dollars as \$ only in escaped mode. All formula text is HTML-escaped. */
static void html_render(cmark_syntax_extension *extension,
    cmark_html_renderer *renderer, cmark_node *node, cmark_event_type event,
    int options)
{
    math_data *data = (math_data *)cmark_node_get_user_data(node);
    const char *source;
    (void)extension;
    if (event != CMARK_EVENT_ENTER) {
        return;
    }
    source = cmark_node_get_literal(node);
    if (data->kind == ESCAPED_DOLLAR) {
        cmark_strbuf_puts(renderer->html,
            options & DOCMAKER_OPT_MATH_ESCAPED ? "\\$" : "$");
    } else if (options & DOCMAKER_OPT_MATH_STRUCTURED) {
        cmark_strbuf_puts(renderer->html, data->display ?
            "<span class=\"math\" data-math-style=\"display\">" :
            "<span class=\"math\" data-math-style=\"inline\">");
        houdini_escape_html0(renderer->html,
            (const unsigned char *)source + data->body_offset, data->body_length, 0);
        cmark_strbuf_puts(renderer->html, "</span>");
    } else {
        houdini_escape_html0(renderer->html, (const unsigned char *)source,
            (bufsize_t)strlen(source), 0);
    }
}

/* Preserve literal source for non-HTML renderers instead of adding code syntax. */
static void source_render(cmark_syntax_extension *extension,
    cmark_renderer *renderer, cmark_node *node, cmark_event_type event,
    int options)
{
    (void)extension;
    (void)options;
    if (event == CMARK_EVENT_ENTER) {
        renderer->out(renderer, node, cmark_node_get_literal(node), false, LITERAL);
    }
}

/* Supply an extension type name while retaining the underlying cmark node type. */
static const char *type_string(cmark_syntax_extension *extension, cmark_node *node)
{
    math_data *data = (math_data *)cmark_node_get_user_data(node);
    (void)extension;
    return data->kind == ESCAPED_DOLLAR ? "escaped_dollar" : "math";
}

/* Retain the original block's source coordinates on replacement nodes. */
static void copy_position(cmark_node *target, cmark_node *source)
{
    target->start_line = source->start_line;
    target->start_column = source->start_column;
    target->end_line = source->end_line;
    target->end_column = source->end_column;
}

/* Replace and free a block with a paragraph containing one math leaf.
 * Copy source and body bounds before freeing the original node's storage. */
static void replace_math_block(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *node, const unsigned char *source, int length,
    int body_offset, int body_length)
{
    cmark_node *paragraph = cmark_node_new_with_mem(CMARK_NODE_PARAGRAPH, parser->mem);
    cmark_node *math = literal_node(extension, parser, source, length, MATH_SOURCE, 2);
    math_data *data = (math_data *)cmark_node_get_user_data(math);
    int fence_offset;
    if (cmark_node_get_fenced(node, &data->fence_length, &fence_offset,
            &data->fence_character)) {
        const char *literal = cmark_node_get_literal(node);
        for (; *literal; ++literal) {
            data->fence_content_lines += *literal == '\n';
        }
    }
    data->body_offset = body_offset;
    data->body_length = body_length;
    copy_position(paragraph, node);
    copy_position(math, node);
    cmark_node_append_child(paragraph, math);
    cmark_node_insert_before(node, paragraph);
    cmark_node_free(node);
}

/* Expose original fence details for diagnostics after math transformation. */
int cmark_gfm_math_get_fenced(cmark_node *node, int *length, char *character,
    int *content_lines)
{
    math_data *data;
    if (node->user_data_free_func != free_data ||
            (data = (math_data *)cmark_node_get_user_data(node)) == NULL ||
            data->fence_length == 0) {
        return 0;
    }
    *length = data->fence_length;
    *character = data->fence_character;
    *content_lines = data->fence_content_lines;
    return 1;
}

/* Copy reference values without cleaning already-decoded URLs a second time. */
static void copy_reference(cmark_map *target, cmark_map *source,
    cmark_map_entry *entry, size_t age)
{
    cmark_reference *original = (cmark_reference *)entry;
    cmark_reference *copy = (cmark_reference *)target->mem->calloc(1, sizeof(*copy));
    size_t length = strlen((const char *)entry->label);
    copy->entry = *entry;
    copy->entry.age = age;
    copy->entry.label = (unsigned char *)target->mem->calloc(length + 1, 1);
    memcpy(copy->entry.label, entry->label, length);
    cmark_chunk_set_cstr(target->mem, &copy->url,
        cmark_chunk_to_cstr(source->mem, &original->url));
    cmark_chunk_set_cstr(target->mem, &copy->title,
        cmark_chunk_to_cstr(source->mem, &original->title));
    copy->entry.next = target->refs;
    target->refs = &copy->entry;
    ++target->size;
}

/* Seed a fallback reference map with independent copies and unchanged ages. */
static void copy_references(cmark_map *target, cmark_map *source)
{
    cmark_map_entry *entry;
    for (entry = source->refs; entry; entry = entry->next) {
        copy_reference(target, source, entry, entry->age);
    }
}

/* Leave \$ for the inline hook rather than letting cmark consume its escape. */
static int math_ispunct(char character)
{
    return character != '$' && cmark_ispunct((unsigned char)character);
}

/* A rejected $$ block has already suppressed normal Markdown block parsing.
 * Reassemble its source with any paragraphs it interrupted, then reparse it
 * with dollar blocks disabled but inline math and other extensions enabled.
 * Seed existing references; postprocessing imports newly discovered definitions
 * at their original document position. Move the parsed nodes back into the
 * original tree and return the imported count so the caller can refresh links
 * outside this block after all definitions have been restored. */
static int reparse_block(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *node, int imported_references_before)
{
    math_data *data = (math_data *)cmark_node_get_user_data(node);
    cmark_syntax_extension *inline_math = create_extension(0);
    cmark_parser *fallback = cmark_parser_new_with_mem(
        parser->options | DOCMAKER_OPT_DEFER_FOOTNOTES, parser->mem);
    cmark_node *root, *child;
    cmark_iter *iter;
    cmark_llist *item;
    cmark_event_type event;
    cmark_strbuf source = CMARK_BUF_INIT(parser->mem);
    cmark_node *previous = cmark_node_previous(node);
    cmark_node *next = cmark_node_next(node);
    int start_line = node->start_line;
    fallback_context context;

    if (data->interrupted_paragraph && previous &&
            cmark_node_get_type(previous) == CMARK_NODE_PARAGRAPH) {
        math_data *original = previous->user_data_free_func == free_data ?
            (math_data *)cmark_node_get_user_data(previous) : NULL;
        cmark_strbuf *content = original && original->kind == PARAGRAPH_SOURCE ?
            &original->source : &previous->content;
        cmark_strbuf_put(&source, content->ptr, content->size);
        start_line = previous->start_line;
        cmark_node_free(previous);
    }
    cmark_strbuf_put(&source, data->source.ptr, data->source.size);
    if (next && cmark_node_get_type(next) == CMARK_NODE_PARAGRAPH &&
            next->start_line == node->end_line + 1) {
        math_data *original = next->user_data_free_func == free_data ?
            (math_data *)cmark_node_get_user_data(next) : NULL;
        cmark_strbuf *content = original && original->kind == PARAGRAPH_SOURCE ?
            &original->source : &next->content;
        cmark_strbuf_put(&source, content->ptr, content->size);
        cmark_node_free(next);
    }

    copy_references(fallback->refmap, parser->refmap);
    context.references = parser->refmap;
    context.seeded = fallback->refmap->size;
    context.imported_reference_count = 0;
    context.boundary = data->references_before + (size_t)imported_references_before;
    cmark_syntax_extension_set_private(inline_math, &context, NULL);
    for (item = parser->syntax_extensions; item; item = item->next) {
        cmark_parser_attach_syntax_extension(fallback,
            item->data == extension ? inline_math : (cmark_syntax_extension *)item->data);
    }
    cmark_parser_set_backslash_ispunct_func(fallback, math_ispunct);
    cmark_parser_feed(fallback, (const char *)source.ptr, source.size);
    root = cmark_parser_finish(fallback);
    iter = cmark_iter_new(root);
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        if (event != CMARK_EVENT_ENTER) {
            continue;
        }
        child = cmark_iter_get_node(iter);
        child->start_line += start_line - 1;
        child->end_line += start_line - 1;
        if (child->user_data_free_func == free_data) {
            math_data *original = (math_data *)cmark_node_get_user_data(child);
            if (original->kind == PARAGRAPH_SOURCE) {
                original->first_line += start_line - 1;
            }
        }
        if (cmark_node_get_syntax_extension(child) == inline_math) {
            cmark_node_set_syntax_extension(child, extension);
        }
    }
    cmark_iter_free(iter);
    while ((child = cmark_node_first_child(root)) != NULL) {
        cmark_node_insert_before(node, child);
    }
    cmark_node_free(root);
    cmark_parser_free(fallback);
    cmark_syntax_extension_free(cmark_get_default_mem_allocator(), inline_math);
    cmark_node_free(node);
    cmark_strbuf_free(&source);
    return context.imported_reference_count;
}

/* Rebuild inline children against the final reference map after fallback adds
 * definitions. Restore extension special characters around cmark's inline pass. */
static void refresh_inlines(cmark_parser *parser, cmark_node *root)
{
    cmark_iter *iter = cmark_iter_new(root);
    cmark_event_type event;
    cmark_llist *item, *character;
    for (item = parser->inline_syntax_extensions; item; item = item->next) {
        cmark_syntax_extension *ext = (cmark_syntax_extension *)item->data;
        for (character = ext->special_inline_chars; character; character = character->next) {
            cmark_inlines_add_special_character((unsigned char)(size_t)character->data,
                ext->emphasis);
        }
    }
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        cmark_node *node = cmark_iter_get_node(iter);
        cmark_syntax_extension *ext = cmark_node_get_syntax_extension(node);
        int contains_inlines = ext && ext->contains_inlines_func ?
            ext->contains_inlines_func(ext, node) :
            (node->type == CMARK_NODE_PARAGRAPH || node->type == CMARK_NODE_HEADING);
        if (event == CMARK_EVENT_ENTER && contains_inlines && node->content.size) {
            cmark_node *child;
            /* The iterator must skip children that are about to be replaced. */
            cmark_iter_reset(iter, node, CMARK_EVENT_EXIT);
            while ((child = cmark_node_first_child(node)) != NULL) {
                cmark_node_free(child);
            }
            cmark_parse_inlines(parser, node, parser->refmap, parser->options);
        }
    }
    cmark_iter_free(iter);
    for (item = parser->inline_syntax_extensions; item; item = item->next) {
        cmark_syntax_extension *ext = (cmark_syntax_extension *)item->data;
        for (character = ext->special_inline_chars; character; character = character->next) {
            cmark_inlines_remove_special_character((unsigned char)(size_t)character->data,
                ext->emphasis);
        }
    }
    cmark_consolidate_text_nodes(root);
}

/* Insert fallback definitions ahead of later definitions, retaining precedence. */
static void import_fallback_references(cmark_parser *parser, fallback_context *context)
{
    cmark_map_entry *entry;
    size_t count = 0;
    if (!context) {
        return;
    }
    for (entry = parser->refmap->refs; entry; entry = entry->next) {
        count += entry->age >= context->seeded;
    }
    if (count) {
        context->references->mem->free(context->references->sorted);
        context->references->sorted = NULL;
        context->references->size = 0;
        for (entry = context->references->refs; entry; entry = entry->next) {
            if (entry->age >= context->boundary) {
                entry->age += count;
            }
            ++context->references->size;
        }
    }
    for (entry = parser->refmap->refs; entry; entry = entry->next) {
        if (entry->age >= context->seeded) {
            copy_reference(context->references, parser->refmap, entry,
                context->boundary + entry->age - context->seeded);
            ++context->imported_reference_count;
        }
    }
}

/* Replace valid dollar blocks, or reparse invalid ones as ordinary Markdown.
 * Return the number of newly imported references; node is freed in either case. */
static int finish_dollar_block(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *node, math_data *data,
    int imported_references_before)
{
    if (data->closed && data->nonblank) {
        int length = data->source.size;
        if (length && data->source.ptr[length - 1] == '\n') {
            --length;
        }
        replace_math_block(extension, parser, node, data->source.ptr, length,
            data->body_offset, data->body_length);
        return 0;
    }
    return reparse_block(extension, parser, node, imported_references_before);
}

/* Ordinary fenced code has already been parsed by cmark; only math is replaced. */
static void convert_math_fence(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *node)
{
    const char *info, *expression;
    int fence_length, fence_offset, expression_length;
    char fence_character;
    cmark_strbuf source = CMARK_BUF_INIT(parser->mem);
    if (!cmark_node_get_fenced(node, &fence_length, &fence_offset, &fence_character) ||
            (info = cmark_node_get_fence_info(node)) == NULL ||
            strncmp(info, "math", 4) != 0 ||
            (info[4] != 0 && !cmark_isspace((unsigned char)info[4]))) {
        return;
    }
    expression = cmark_node_get_literal(node);
    expression_length = (int)strlen(expression);
    cmark_strbuf_puts(&source, "$$\n");
    cmark_strbuf_puts(&source, expression);
    if (source.ptr[source.size - 1] != '\n') {
        cmark_strbuf_putc(&source, '\n');
    }
    cmark_strbuf_puts(&source, "$$");
    replace_math_block(extension, parser, node, source.ptr, source.size,
        3, expression_length);
    cmark_strbuf_free(&source);
}

/* Finalize math blocks and fences after cmark finishes parsing. Collect block
 * nodes before replacing them, then refresh links if fallback added definitions. */
static cmark_node *postprocess(cmark_syntax_extension *extension,
    cmark_parser *parser, cmark_node *root)
{
    cmark_iter *iter = cmark_iter_new(root);
    cmark_llist *blocks = NULL, **tail = &blocks, *item;
    cmark_event_type event;
    cmark_node *node;
    int imported_reference_count = 0;
    import_fallback_references(parser, (fallback_context *)
        cmark_syntax_extension_get_private(extension));
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        node = cmark_iter_get_node(iter);
        if (event == CMARK_EVENT_ENTER &&
                cmark_node_get_type(node) == CMARK_NODE_CODE_BLOCK) {
            item = (cmark_llist *)parser->mem->calloc(1, sizeof(*item));
            item->data = node;
            *tail = item;
            tail = &item->next;
        }
    }
    cmark_iter_free(iter);
    /* Collect leaves first, so replacement cannot invalidate an iterator. */
    for (item = blocks; item; item = item->next) {
        math_data *data;
        node = (cmark_node *)item->data;
        data = (math_data *)cmark_node_get_user_data(node);
        if (cmark_node_get_syntax_extension(node) == extension && data) {
            imported_reference_count += finish_dollar_block(extension, parser,
                node, data, imported_reference_count);
        } else {
            convert_math_fence(extension, parser, node);
        }
    }
    cmark_llist_free(parser->mem, blocks);
    if (imported_reference_count) {
        /* Definitions inside rejected blocks also apply to outside links. */
        parser->refmap->ref_size = 0;
        refresh_inlines(parser, root);
    }
    return root;
}

/* Configure shared matching/rendering hooks. Disable dollar-block continuation
 * for the temporary extension used when reparsing rejected blocks. */
static cmark_syntax_extension *create_extension(int blocks)
{
    cmark_mem *mem = cmark_get_default_mem_allocator();
    cmark_syntax_extension *extension = cmark_syntax_extension_new("math");
    cmark_llist *characters = cmark_llist_append(mem, NULL, (void *)'$');
    cmark_syntax_extension_set_special_inline_chars(extension, characters);
    cmark_syntax_extension_set_match_inline_func(extension, match_inline);
    cmark_syntax_extension_set_get_type_string_func(extension, type_string);
    cmark_syntax_extension_set_html_render_func(extension, html_render);
    cmark_syntax_extension_set_commonmark_render_func(extension, source_render);
    cmark_syntax_extension_set_plaintext_render_func(extension, source_render);
    cmark_syntax_extension_set_latex_render_func(extension, source_render);
    cmark_syntax_extension_set_man_render_func(extension, source_render);
    cmark_syntax_extension_set_postprocess_func(extension, postprocess);
    cmark_syntax_extension_set_open_block_func(extension, open_block);
    if (blocks) {
        cmark_syntax_extension_set_match_block_func(extension, match_block);
    }
    return extension;
}

/* Construct a math extension with both inline and dollar-block recognition. */
cmark_syntax_extension *cmark_gfm_math_create_extension(void)
{
    return create_extension(1);
}

/* Plugin registration callback: publish the extension under the name "math". */
static int register_math(cmark_plugin *plugin)
{
    return cmark_plugin_register_syntax_extension(plugin,
        cmark_gfm_math_create_extension());
}

/* Register once with cmark's global registry; this does not enable any parser. */
void cmark_gfm_math_extension_ensure_registered(void)
{
    static int registered = 0;
    if (!registered) {
        cmark_register_plugin(register_math);
        registered = 1;
    }
}

/* cmark appends attached extensions. Move the newly attached one to the front. */
static void move_last_extension_first(cmark_llist **extensions)
{
    cmark_llist **link = extensions;
    cmark_llist *last;
    while ((*link)->next) {
        link = &(*link)->next;
    }
    last = *link;
    *link = NULL;
    last->next = *extensions;
    *extensions = last;
}

/* Enable math before feeding this parser, ahead of table hooks, and preserve
 * escaped dollars for our inline hook. Repeated attachment is harmless.
 * Return 1 on success, or 0 if the extension cannot be found or attached. */
int cmark_gfm_math_attach(cmark_parser *parser)
{
    cmark_syntax_extension *extension;
    cmark_llist *item;
    cmark_gfm_math_extension_ensure_registered();
    extension = cmark_find_syntax_extension("math");
    for (item = parser->syntax_extensions; item; item = item->next) {
        if (item->data == extension) {
            cmark_parser_set_backslash_ispunct_func(parser, math_ispunct);
            return 1;
        }
    }
    if (!extension || !cmark_parser_attach_syntax_extension(parser, extension)) {
        return 0;
    }
    cmark_parser_set_backslash_ispunct_func(parser, math_ispunct);
    /* Table's block hook accepts ordinary continuation lines. Math must run
     * first to recognize $$ blocks and save untrimmed paragraph source. */
    move_last_extension_first(&parser->syntax_extensions);
    move_last_extension_first(&parser->inline_syntax_extensions);
    return 1;
}
