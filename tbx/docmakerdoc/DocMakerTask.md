# DocMakerTask :factory:

Custom build task for generating documentation

## Syntax

`plan("doc") = DocMakerTask(md)` adds a documentation generation task named `doc` to the build plan `plan` for the Markdown document(s) `md`. The stored extension of each Markdown file must be lowercase `.md`.

Multiple documents may also be specified using `DocMakerTask(md1,md2,...)`.

If a Markdown path's stored spelling cannot be verified, `DocMakerTask` issues `docmaker:UnverifiedPath` and continues using the available spelling.

`DocMakerTask(...,"Root",r)` sets the root folder for shared resources and indexes.

`DocMakerTask(...,"Theme",t)` sets the page theme.

`DocMakerTask(...,"MathMode",m)` controls math recognition and rendering.

`DocMakerTask(...,"Syntax",sh)` controls code syntax highlighting.

`DocMakerTask(...,"Stylesheets",css)` includes custom stylesheets.

`DocMakerTask(...,"Scripts",js)` includes custom scripts.

See [`docconvert`](docconvert.md) for more details of conversion options.

`DocMakerTask(...,"Level",n)` sets the batching level for running examples.

`DocMakerTask(...,"FigureSize",s)` sets the default figure size.

`DocMakerTask(...,"FigureTheme",f)` sets the figure theme.

See [`docrun`](docrun.md) for more details of execution options.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `md`:arrow_right: | Markdown document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | yes |
| `Root`:arrow_right: | root folder for shared resources and indexes, as an absolute or relative path | string | |
| `RootMode` | root selection mode: `auto` or `manual`; default is `auto` | string | |
| `Theme`:arrow_right: | page theme: `light`, `dark`, or `auto`; default is `auto` | string | |
| `MathMode`:arrow_right: | math recognition and rendering: `off`, `plain`, or `typeset`; default is `off` | string | |
| `Syntax`:arrow_right: | syntax highlighting: `on` or `off`; default is `on` | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `Stylesheets`:arrow_right: | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `Scripts`:arrow_right: | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | :test_tube: |
| `Level`:arrow_right: | batching level, from 0 to 7; default is 0 | double | :test_tube: |
| `FigureSize`:arrow_right: | default figure size `[width height]` in default figure `Units` | double | |
| `FigureTheme`:arrow_right: | figure theme passed to `docrun` as `Theme`: `none`, `light`, `dark`, or `auto`; default is `none` | string or [theme](https://www.mathworks.com/help/matlab/ref/theme.html) | |

## Incremental builds

MATLAB Build Tool can skip tasks whose inputs and outputs are unchanged since the last successful run.

`DocMakerTask` tracks the Markdown files, `helptoc.md`, and options as inputs, and monitors the following outputs:

* An HTML file beside each Markdown file
* Index files `info.xml` and `helptoc.xml` in `Root`
* Resources folder `resources` in `Root`
* Search database folder `helpsearch-v4` (or similar) in `Root`

## Root selection

If `Root` is not set explicitly, then it defaults to the lowest common ancestor of the Markdown source folders, and `RootMode` is `auto`.

If `Root` is set explicitly -- and it must be an ancestor of the Markdown source folders -- then `RootMode` flips to `manual`. Flip `RootMode` back to `auto` to restore the default.

## Examples
To generate documentation for all Markdown files in a folder and its subfolders, using the light theme and a figure size of 600-by-400 pixels, add the following task to the build plan.
```matlab
md = fullfile(doc,"**","*.md"); % Markdown documents
plan("doc") = DocMakerTask(md,"Theme","light","FigureSize",[600 400],"FigureTheme","light"); 
```

To generate documentation with different options for different Markdown files, create multiple tasks. For example, to process one file in the root folder without typesetting and another file in a subfolder with typesetting, specify `Root` explicitly so the tasks reuse a single copy of the stylesheets and scripts.

```matlab
plan("summary") = DocMakerTask("docs/summary.md"); % Root auto, MathMode off 
plan("details") = DocMakerTask("docs/sub/details.md","Root","docs","MathMode","typeset"); 
```

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
