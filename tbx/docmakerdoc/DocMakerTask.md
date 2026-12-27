# DocMakerTask :factory:

Custom build task for generating documentation

## Syntax

`plan("doc") = DocMakerTask(md)` adds a documentation generation task named `doc` to the build plan `plan` for the Markdown document(s) `md`.

Multiple documents may also be specified using `DocMakerTask(md1,md2,...)`.

Explicit paths accept `.md` extensions in any case. Wildcards follow the filesystem's case rules, so `docs/**/*.md` can miss `docs/Reference.MD` on a case-sensitive filesystem.

`plan("doc") = DocMakerTask(...,"Theme",t)` sets the theme `t`. `Theme="light"` and `Theme="dark"` select a fixed theme; `Theme="auto"` selects a responsive theme (default). For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.

`plan("doc") = DocMakerTask(...,"Stylesheets",css)` includes the stylesheet(s) `css`.

`plan("doc") = DocMakerTask(...,"Scripts",js)` includes the script(s) `js`. Scripts are included at the end of the body in the order specified to ensure that the HTML content is loaded and rendered before the scripts run. :test_tube:

`plan("doc") = DocMakerTask(...,"Root",r)` publishes shared resources and indexes under the folder `r` and selects manual root mode. Specify a folder that contains all the Markdown documents. In automatic mode, the root is the lowest common ancestor of the source folders.

`plan("doc") = DocMakerTask(...,"MathMode",m)` selects how mathematical expressions in Markdown are handled. `MathMode="off"` (default) treats them as ordinary Markdown, `MathMode="plain"` recognizes math and preserves its source as visible text without typesetting, and `MathMode="typeset"` recognizes math and typesets it with KaTeX. Specify inline math between single dollar symbols (`$`), and display math between double dollar symbols (`$$`).

`plan("doc") = DocMakerTask(...,"Syntax",sh)` controls syntax highlighting. `Syntax="on"` (default) highlights tagged code fences with a supported grammar. `Syntax="off"` displays plain code. The task executes MATLAB examples in either mode.

`plan("doc") = DocMakerTask(...,"Level",n)` sets the batching level `n`. With `Level=0` (default), all blocks in a document are run in a single batch. With `Level=n`, each level-n heading is run as a separate batch, with the workspace cleared and figures closed between batches. With `Level=7`, each block is run as a separate batch.

`plan("doc") = DocMakerTask(...,"FigureSize",s)` sets the default figure size `s`. Size is `[width height]` in default figure `Units`.

`plan("doc") = DocMakerTask(...,"FigureTheme",f)` sets the figure theme `f`. `FigureTheme="none"` (default) captures each figure with its existing theme. `FigureTheme="light"` and `FigureTheme="dark"` select a fixed theme, and `FigureTheme="auto"` selects a responsive theme. You can also specify a scalar `GraphicsTheme` object. For viewing as part of the MATLAB documentation, especially prior to R2025a, light mode works best. For viewing standalone, responsive mode works well.


| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `md`:arrow_right: | Markdown document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | yes |
| `t`:arrow_right: | theme: `light`, `dark`, or `auto`; default is `auto` | string(s) | |
| `css`:arrow_right: | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `js`:arrow_right: | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | :test_tube: |
| `r`:arrow_right: | root folder, as an absolute or relative path; default is the lowest common ancestor of `md` | string | |
| `m`:arrow_right: | math handling: `off`, `plain`, or `typeset`; default is `off` | string | |
| `sh`:arrow_right: | syntax highlighting (`on`, default, or `off`) | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `n`:arrow_right: | batching level, from 0 to 7; default is 0 | double | :test_tube: |
| `s`:arrow_right: | default figure size, in default figure `Units` | double | |
| `f`:arrow_right: | figure theme: `none`, `light`, `dark`, or `auto`; default is `none` | string or `GraphicsTheme` | |


## Examples
Add a documentation generation task to the build plan for all Markdown documents in the folder `doc`. Use light theme for the documentation files and figure snapshots, and specify a figure size of 600-by-400 pixels.
```matlab
md = fullfile(doc,"**","*.md"); % Markdown documents
plan("doc") = DocMakerTask(md,"Theme","light","FigureSize",[600 400],"FigureTheme","light"); 
```
`DocMakerTask` derives its read-only output declarations for incremental builds and cleanup.

* One `.html` file beside each selected Markdown source
* The index files: `fullfile(doc,["info.xml", "helptoc.xml"])`
* The resources folder: `fullfile(doc,"resources")`
* The search database folder: `fullfile(doc,"helpsearch-v*")`

An explicit `Root` sets the location of the shared resources, XML indexes, and search database. HTML files are generated beside their Markdown sources. For example, with `docs/helptoc.md` and `docs/nested/guide.md`:

```matlab
plan("doc") = DocMakerTask("docs/nested/guide.md","Root","docs");
```

This task declares `docs/nested/guide.html`, `docs/info.xml`, `docs/helptoc.xml`, `docs/resources`, and `docs/helpsearch-v*` as outputs. Absolute and relative roots resolve to the same absolute output paths. Read `plan("doc").Root` to get the effective absolute publishing folder. Set `plan("doc").RootMode = "auto"` to infer the root again. To change the Markdown source selection, create a new task. Wildcards are evaluated against the current files. An empty selection yields zero new HTML files. A manual root still supplies the shared output declarations and the task indexes that folder.

Build Tool tracks the Markdown sources, `helptoc.md` in the publishing root, custom stylesheets and scripts, and the conversion and execution settings. A change to `helptoc.md` triggers a rebuild even when it is outside the Markdown selection.

For further examples of using the task inputs, see [`docconvert`](docconvert.md), [`docrun`](docrun.md), and [`docindex`](docindex.md).

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
