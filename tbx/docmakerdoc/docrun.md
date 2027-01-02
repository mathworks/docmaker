# docrun :runner:

Run MATLAB code in HTML documents and insert output

## Syntax

`docrun(html)` runs MATLAB code blocks in the HTML document(s) `html` and inserts the textual and graphical output. The stored extension of each file must be lowercase `.html`.

Multiple documents may also be specified using `docrun(html1,html2,...)`.

`docrun(...,"Level",n)` sets the batching level `n`. With `Level=0` (default), all MATLAB code blocks in a document share one batch, with workspace data and figures carried over from one block to the next. For `Level` values 1 through 6, each heading at the corresponding level starts a fresh batch with its own workspace. With `Level=7`, each executable MATLAB code block runs as a separate batch.

`docrun(...,"FigureSize",s)` sets the default figure size `s`. Size is `[width height]` in default figure `Units`.

`docrun(...,"Theme",t)` sets the figure theme `t`. `Theme="none"` (default) captures each figure with its existing theme. `Theme="light"` and `Theme="dark"` select a fixed theme, and `Theme="auto"` selects a responsive theme. You can also specify a scalar `GraphicsTheme` object. For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.

`html = docrun(...)` returns the names of the HTML document(s) modified.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `html`:arrow_right: | HTML document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | yes |
| `n`:arrow_right: | batching level, from 0 to 7; default is 0 | double | :test_tube: |
| `s`:arrow_right: | default figure size, in default figure `Units` | double | |
| `t`:arrow_right: | figure theme: `none`, `light`, `dark`, or `auto`; default is `none` | string or [theme](https://www.mathworks.com/help/matlab/ref/theme.html) | |
| :arrow_right:`html` | HTML document(s) modified, as absolute path(s) | string(s) | |

## Examples

Run the MATLAB code in all HTML documents in `mickey` and its subfolders.

```matlab
docrun("mickey/**/*.html") 
```

Run the MATLAB code in two specified HTML documents.

```matlab
docrun(["mickey/pluto.html" "mickey/donald.html"]) 
```

Capture figures in the light theme with a 600-by-400 default figure size in the default figure `Units`. `docrun` restores the previous default figure size when it completes.

```matlab
docrun("mickey/pluto.html","Theme","light","FigureSize",[600 400]) 
```

## MATLAB input

`docconvert` converts `matlab` fenced code blocks to `<pre><code class="language-matlab">...</code></pre>`. `docrun` executes the code in these blocks.

**Markdown source:**

````
```matlab
disp("Hello")
```
````

To make a MATLAB code block display-only, add a trailing space to the last line of code.

## MATLAB output

`docrun` inserts a `<div class="docmaker-output">` immediately after each code block that produces output. Command Window output appears first as plain text in a `<pre>`. Snapshots of any figures the code creates or changes follow, each in an `<img>`.

```html
<div class="docmaker-output">
  <pre>...</pre>
  <img src="..." />
  <img src="..." />
</div>
```

**Command Window output:**

```matlab
m = magic(4)
```

**Figure:**

```matlab
f = figure();
peaks
```

**Error message:**

```matlab
m = magick(4)
```

On a rerun, `docrun` removes the previous output before inserting new output.

## Execution and batching

By default, `docrun` executes executable MATLAB code blocks in a document in document order, as one batch.

`docrun` executes *arbitrary* MATLAB code. **Only run code from people or organizations you trust.**

If an HTML path's stored spelling cannot be verified, `docrun` issues `docmaker:UnverifiedPath` and continues using the available spelling.

If an error occurs in a block, `docrun` issues a warning with identifier `docmaker:OperationFailed` and continues with the next block.

Like a MATLAB [live script](https://www.mathworks.com/help/matlab/matlab_prog/create-live-scripts.html), each code block can use variables and figures created by earlier blocks in the same batch. The document runs in a dedicated MATLAB [workspace](workspace.md), separate from the MATLAB base workspace. This separation helps make execution reproducible and keeps document variables separate from base workspace variables. At the end of each batch, `docrun` closes figures created during that batch.

Use the `Level` option to divide a document into batches. For `Level` values 1 through 6, a heading at the selected level starts a fresh batch with its own workspace. For example, with `Level=2`, code blocks under each `<h2>` (`##`) section share that section's workspace and figures.

With `Level=7`, each executable MATLAB code block runs as a separate batch with its own workspace.

## Display scaling

Display scaling is a feature that adjusts the size of elements on screen to ensure they are easily readable and usable, regardless of the resolution of your display. This is particularly useful for high-resolution displays, where elements can appear too small to see comfortably at the native resolution.

`docrun` uses `getframe` to capture figures at the display’s native resolution. At higher display scaling, the PNG can be larger in pixels than the figure size specified in MATLAB. Since version 0.4.0, `docrun` sets the image’s display width in HTML to the figure’s width in MATLAB pixels and preserves the image’s aspect ratio.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
