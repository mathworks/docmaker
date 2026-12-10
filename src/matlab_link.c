/* Preserve MATLAB commands using HTML escaping, without URL encoding.
 * Copyright 2026 The MathWorks, Inc.
 */
#include <string.h>

#include "houdini.h"
#include "render.h"
#include "syntax_extension.h"
#include "matlab_link.h"

static int is_matlab_url(const char *url)
{
    static const char scheme[] = "matlab:";
    size_t i;
    if (url == NULL) {
        return 0;
    }
    for (i = 0; i < sizeof(scheme) - 1; ++i) {
        unsigned char c = (unsigned char)url[i];
        if (c >= 'A' && c <= 'Z') {
            c += 'a' - 'A';
        }
        if (c != scheme[i]) {
            return 0;
        }
    }
    return 1;
}

static void escape_attribute(cmark_html_renderer *renderer,
    const char *value)
{
    houdini_escape_html0(renderer->html, (const unsigned char *)value,
        (bufsize_t)strlen(value), 0);
}

static void render_link(cmark_syntax_extension *extension,
    cmark_html_renderer *renderer, cmark_node *node,
    cmark_event_type event, int options)
{
    const char *title;
    (void)extension;
    (void)options;
    if (event == CMARK_EVENT_ENTER) {
        cmark_strbuf_puts(renderer->html, "<a href=\"");
        escape_attribute(renderer, cmark_node_get_url(node));
        cmark_strbuf_puts(renderer->html, "\"");
        title = cmark_node_get_title(node);
        if (title != NULL && title[0] != '\0') {
            cmark_strbuf_puts(renderer->html, " title=\"");
            escape_attribute(renderer, title);
            cmark_strbuf_puts(renderer->html, "\"");
        }
        cmark_strbuf_puts(renderer->html, ">");
    } else if (event == CMARK_EVENT_EXIT) {
        cmark_strbuf_puts(renderer->html, "</a>");
    }
}

cmark_syntax_extension *docmaker_matlab_links(cmark_node *document)
{
    cmark_syntax_extension *extension =
        cmark_syntax_extension_new("matlab_link");
    cmark_iter *iter = cmark_iter_new(document);
    cmark_event_type event;
    cmark_node *node;
    cmark_syntax_extension_set_html_render_func(extension, render_link);
    while ((event = cmark_iter_next(iter)) != CMARK_EVENT_DONE) {
        node = cmark_iter_get_node(iter);
        if (event == CMARK_EVENT_ENTER &&
            cmark_node_get_type(node) == CMARK_NODE_LINK &&
            is_matlab_url(cmark_node_get_url(node))) {
            cmark_node_set_syntax_extension(node, extension);
        }
    }
    cmark_iter_free(iter);
    return extension;
}
