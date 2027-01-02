# Syntax highlighting :art:

DocMaker adds language-specific syntax highlighting to code blocks.

## Options

Use the `Syntax` option in [`docconvert`](docconvert.md) and [`DocMakerTask`](DocMakerTask.md) to control syntax highlighting.

| Value | Behavior |
| --- | --- |
| `on` (default) | Highlights fenced code with a supported language tag. |
| `off` | Displays fenced code as plain code. |

## Code blocks

A [fenced code block](https://spec.commonmark.org/0.31.2/#fenced-code-blocks) is a Markdown block for displaying code. It begins with an opening fence, typically three consecutive backticks or tildes, followed optionally by a language tag. When present, the closing fence uses the same character and is at least as long as the opening fence.

DocMaker applies syntax highlighting to fenced code blocks, using the language tag to select the highlighting rules.

**Markdown input:**

````markdown
```matlab
values = 1:5;
% Compute the sum.
total = sum(values);
```
````

**Rendered result:**

```matlab
values = 1:5;
% Compute the sum.
total = sum(values);
```

## Supported languages

DocMaker bundles a selection of [highlight.js languages](https://highlightjs.readthedocs.io/en/latest/supported-languages.html), plus MATLAB. Common fence tags include `matlab`, `c`, `javascript`, `css`, `markdown`, and `python`.

## HTML generation and rendering

A fenced code block produces a `<pre>` element containing a `<code>` element. For example, a `matlab` fence produces

```html
<pre><code class="language-matlab">...</code></pre>
```

With `Syntax="on"`, highlight.js runs in the browser and uses the `language-...` class to select a grammar and tokenize the code. A rendering script then maps the token classes to GitHub Markdown classes. With `Syntax="off"`, the code block uses the page’s plain code styling.

The bundled GitHub Markdown stylesheet colors the tokens according to the page `Theme`. The `light` and `dark` themes use fixed color schemes, and `auto` follows the system theme.

Syntax colors may differ from those in the MATLAB Editor.

Highlighting works offline because the page loads the scripts and stylesheet from the output `resources` folder.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
