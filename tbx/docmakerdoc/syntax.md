# Syntax highlighting :art:

DocMaker adds language-specific syntax highlighting to fenced code blocks in generated HTML.

## Options

Use the `Syntax` option in [`docconvert`](docconvert.md) and [`DocMakerTask`](DocMakerTask.md) to control syntax highlighting.

| Value | Behavior |
| --- | --- |
| `on` (default) | Highlights fenced code with a supported language tag. |
| `off` | Displays fenced code as plain code. |

## Supported languages

DocMaker supports the [highlight.js core languages](https://highlightjs.readthedocs.io/en/latest/supported-languages.html), plus MATLAB. Common fence tags include `matlab`, `c`, `javascript` (or `js`), `css`, `markdown` (or `md`), and `python` (or `py`).

Put the language tag immediately after the opening fence. Fences with an unknown tag and fences without a tag stay plain.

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

## Rendering

With `Syntax="on"`, the browser highlights fenced code with highlight.js. Highlighting works offline because DocMaker copies the scripts and stylesheets to the output `resources` folder.

Colors follow the page `Theme`. The `light` and `dark` themes use fixed color schemes, and `auto` follows the system theme.

Syntax colors may differ from those in the MATLAB Editor.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
