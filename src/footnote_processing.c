/* Copyright 2027 The MathWorks, Inc. */

#include <stdio.h>

#include "footnote_options.h"
#include "footnotes.h"
#include "node.h"
#include "parser.h"

typedef struct {
    cmark_map *definitions;
    cmark_footnote **numbered;
    unsigned int count;
} footnote_context;

static void collect_definitions(cmark_node *root, cmark_map *definitions)
{
    cmark_iter *iter = cmark_iter_new(root);
    cmark_event_type event;
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        cmark_node *node = cmark_iter_get_node(iter);
        if (event == CMARK_EVENT_EXIT && node->type == CMARK_NODE_FOOTNOTE_DEFINITION) {
            cmark_footnote_create(definitions, node);
        }
    }
    cmark_iter_free(iter);
}

static void restore_reference_text(cmark_node *reference, cmark_mem *mem)
{
    cmark_node *text = cmark_node_new_with_mem(CMARK_NODE_TEXT, mem);
    cmark_strbuf literal = CMARK_BUF_INIT(mem);
    cmark_strbuf_puts(&literal, "[^");
    cmark_strbuf_put(&literal, reference->as.literal.data, reference->as.literal.len);
    cmark_strbuf_putc(&literal, ']');
    text->as.literal = cmark_chunk_buf_detach(&literal);
    cmark_node_replace(reference, text);
    cmark_node_free(reference);
}

static void number_reference(footnote_context *context, cmark_footnote *note,
    cmark_node *reference)
{
    cmark_mem *mem = context->definitions->mem;
    char number[32];
    cmark_strbuf literal = CMARK_BUF_INIT(mem);
    if (!note->ix) {
        context->numbered[context->count++] = note;
        note->ix = context->count;
    }
    reference->parent_footnote_def = note->node;
    reference->footnote.ref_ix = ++note->node->footnote.def_count;
    snprintf(number, sizeof(number), "%u", note->ix);
    cmark_chunk_free(mem, &reference->as.literal);
    cmark_strbuf_puts(&literal, number);
    reference->as.literal = cmark_chunk_buf_detach(&literal);
}

static void move_link_references(cmark_node *link, cmark_llist *references)
{
    /* The iterator has passed the link, so moved references aren't visited again. */
    for (; references; references = references->next) {
        cmark_node *reference = (cmark_node *)references->data;
        cmark_node_insert_after(link, reference);
        link = reference;
    }
}

static void resolve_references(cmark_node *root, footnote_context *context)
{
    cmark_mem *mem = context->definitions->mem;
    cmark_iter *iter = cmark_iter_new(root);
    cmark_node *image = NULL, *link = NULL;
    cmark_llist *link_references = NULL, **tail = &link_references;
    cmark_event_type event;

    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        cmark_node *node = cmark_iter_get_node(iter);
        if (event == CMARK_EVENT_ENTER) {
            if (node != root && node->type == CMARK_NODE_FOOTNOTE_DEFINITION) {
                cmark_iter_reset(iter, node, CMARK_EVENT_EXIT);
            } else if (!image && node->type == CMARK_NODE_IMAGE) {
                image = node;
            } else if (!link && node->type == CMARK_NODE_LINK) {
                link = node;
            }
        } else if (node == image) {
            image = NULL;
        } else if (node == link) {
            move_link_references(link, link_references);
            cmark_llist_free(mem, link_references);
            link = NULL;
            link_references = NULL;
            tail = &link_references;
        } else if (node->type == CMARK_NODE_FOOTNOTE_REFERENCE) {
            cmark_footnote *note = image ? NULL : (cmark_footnote *)
                cmark_map_lookup(context->definitions, &node->as.literal);
            if (!note) {
                restore_reference_text(node, mem);
            } else {
                number_reference(context, note, node);
                if (link) {
                    *tail = (cmark_llist *)mem->calloc(1, sizeof(**tail));
                    (*tail)->data = node;
                    tail = &(*tail)->next;
                }
            }
        }
    }
    cmark_iter_free(iter);
}

void docmaker_process_footnotes(cmark_parser *parser)
{
    cmark_mem *mem = parser->mem;
    footnote_context context = {cmark_footnote_map_new(mem), NULL, 0};
    unsigned int i;
    collect_definitions(parser->root, context.definitions);
    if (context.definitions->size) {
        context.numbered = (cmark_footnote **)mem->calloc(
            context.definitions->size, sizeof(*context.numbered));
    }

    /* Only the body and notes reached from it can contribute references. */
    resolve_references(parser->root, &context);
    for (i = 0; i < context.count; ++i) {
        resolve_references(context.numbered[i]->node, &context);
    }

    cmark_unlink_footnotes_map(context.definitions);
    for (i = 0; i < context.count; ++i) {
        cmark_footnote *note = context.numbered[i];
        cmark_node_append_child(parser->root, note->node);
        note->node = NULL;
    }
    cmark_map_free(context.definitions);
    mem->free(context.numbered);
}
