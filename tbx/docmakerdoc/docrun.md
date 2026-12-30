# docrun :runner:

Run MATLAB code in HTML documents and insert output

## Syntax

`docrun(html)` runs MATLAB code blocks in the HTML document(s) `html` and inserts the textual and graphical output.

Multiple documents may also be specified using `docrun(html1,html2,...)`.

`docrun(...,"Level",n)` sets the batching level `n`. With `Level=0` (default), all MATLAB code blocks in a document share one batch, with workspace data and figures carried over from one block to the next. For `Level` values 1 through 6, each heading at the corresponding level starts a fresh batch with its own workspace. With `Level=7`, each code block runs as a separate batch.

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

## Including MATLAB code

Include MATLAB code in a fenced code block tagged `matlab`. `docrun` executes the code in a private [workspace](workspace.md) and inserts the textual and graphical output immediately after the block.

`docconvert` renders a `matlab` fence as a `<pre>` containing a `<code class="language-matlab">` element. `docrun` uses that class on the direct child to recognize MATLAB code, including when `Syntax="off"`.

For older pages, rerun `docconvert` on the original Markdown before using `docrun`. If a page contains the old MATLAB code or output wrappers, `docrun` warns and skips that page.

**Executable:**

````
```matlab
disp("Hello")
```
````

```matlab
disp("Hello")
```

To include MATLAB code for display only, add a trailing space to the last line of code.

**Display only:**

````
```matlab
disp("Hello") 
```
````

```matlab
disp("Hello") 
```

In this example, the final line is `disp("Hello") `. The block is not executed and so there is no output.

## Execution and batching

`docrun` runs *arbitrary* MATLAB code blocks in HTML documents. **Only run code from people or organizations you trust.**

`docrun` evaluates executable code blocks in document order in a MATLAB [workspace](workspace.md) private to each batch. Variables created in earlier blocks are available to later blocks in the same batch. At the end of each batch, `docrun` closes figures created during that batch.

The batch `Level` controls how `docrun` executes MATLAB code blocks.

- With `Level=0`, all code blocks in a document share one batch.
- For `Level` values 1 through 6, each heading at the corresponding level starts a fresh batch. For example, at `Level=2`, code blocks under `<h3>` (`###`) and deeper headings within an `<h2>` (`##`) section share that section's workspace and figures.
- With `Level=7`, each code block runs as a separate batch.

If an error occurs in a block, `docrun` issues a warning with identifier `docmaker:OperationFailed` and continues with the next block.

## MATLAB output

`docrun` captures messages to the Command Window and monitors creation of new figures and changes to existing figures.

When a code block produces output, `docrun` inserts one `<div class="docmaker-output">` immediately after the source `<pre>`. Command Window text or an error message goes in a `<pre>` at the top of the group, followed by any captured figures. The image source is abbreviated below.

```html
<pre><code class="language-matlab">disp(42)
figure
plot(1:5)
</code></pre>
<div class="docmaker-output">
  <pre>42</pre>
  <img src="…" />
</div>
```

Messages are inserted as plain text, with markup removed.

```matlab
m = magic(4)
```

Figures are inserted at the on-screen size.

```matlab
f = figure();
peaks
```

Error messages are also inserted after the corresponding block.

```matlab
m = magick(4)
```

On each run, `docrun` removes previous output groups before inserting the new results.

### Display scaling

Display scaling is a feature that adjusts the size of elements on screen to ensure they are easily readable and usable, regardless of the resolution of your display. This is particularly useful for high-resolution displays, where elements can appear too small to see comfortably at the native resolution.

`docrun` uses `getframe` to capture screenshots. `getframe` captures screenshots using native resolution, to maximize quality. In versions prior to 0.4.0, this led to inconsistencies in image sizes between applications and machines. From version 0.4.0, `docrun` includes scaled image sizes in the generated HTML.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
