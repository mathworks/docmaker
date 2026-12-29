# docrun :runner:

Run MATLAB code in HTML documents and insert output

## Syntax

`docrun(html)` runs MATLAB code blocks in the HTML document(s) `html` and inserts the textual and graphical output.

Multiple documents may also be specified using `docrun(html1,html2,...)`.

`docrun(...,"Level",n)` sets the batching level `n`. With `Level=0` (default), all blocks in a document are run in a single batch. With `Level=n`, each level-n heading is run as a separate batch, with the workspace cleared and figures closed between batches. With `Level=7`, each block is run as a separate batch.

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

Capture figures in the light theme with a default figure size of 600 by 400 in the default figure units. `docrun` restores the previous default figure size when it completes.

```matlab
docrun("mickey/pluto.html","Theme","light","FigureSize",[600 400]) 
```

## Details

### Steps

Each run consists of 6 steps:
1. Note pre-existing figures
2. Read the HTML document
3. Remove previous MATLAB output
4. Process each MATLAB code block in turn
   1. Run the code
   2. Insert textual output
   3. Insert graphical output
5. Write the modified HTML document
6. Close non-pre-existing figures

### Including MATLAB code

Use a fenced code block tagged `matlab` to include MATLAB code in Markdown.

````
```matlab
x = 0:0.1:10;
plot(x,sin(x))
```
````

To make a code block display only, add trailing whitespace to its last line of code.

[`docconvert`](docconvert.md) wraps MATLAB code blocks in a `<div>` with the class `highlight-source-matlab`. `docrun` uses that class to identify MATLAB code even when `docconvert` ran with `Syntax="off"`. See [Syntax highlighting](syntax.md) for how the code is displayed.

### Executing MATLAB code

`docrun` runs arbitrary MATLAB code blocks in HTML documents. This is a potential vector for malicious attacks. **Only run code from people or organizations you trust.**

`docrun` evaluates each code block in turn in a MATLAB [workspace](workspace.md) private to the batch. Variables created in earlier blocks are available to later blocks in the same batch.

If an error occurs in one block then `docrun` rethrows the error as a warning (identifier `docmaker:OperationFailed`) and moves on to the next block. However, it is likely that an error in an earlier block will lead to further errors in later blocks.

### Inserting MATLAB output

`docrun` captures messages to the command window, and monitors creation of new figures and changes to existing figures.

After *each* code block is executed, `docrun` inserts the messages and figure screenshots into the HTML document, immediately after the corresponding code block.

Messages are inserted as plain text, with markup removed.

```matlab
m = magic(4)
```

Figures are inserted, at the on-screen size.

```matlab
f = figure();
peaks
```

Error messages are also inserted, with the offending statement indicated.

```matlab
m = magick(4)
```

`docrun` inserts MATLAB outputs into HTML documents in `<div>`s with `class` `highlight-output-matlab`. Previous outputs are removed.

### Display scaling

Display scaling is a feature that adjusts the size of elements on screen to ensure they are easily readable and usable, regardless of the resolution of your display. This is particularly useful for high-resolution displays, where elements can appear too small to see comfortably at the native resolution.

`docrun` uses `getframe` to capture screenshots. `getframe` captures screenshots using native resolution, to maximize quality. In versions prior to 0.4.0, this led to inconsistencies in image sizes between applications and machines. From version 0.4.0, `docrun` includes scaled image sizes in the generated HTML.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
