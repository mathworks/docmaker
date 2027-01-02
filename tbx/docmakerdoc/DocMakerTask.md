# DocMakerTask :factory:

Custom build task for generating documentation

## Creation

`t = DocMakerTask(md)` creates a build task for the Markdown document(s) `md`. Wildcards and relative paths are permitted. Files must have the extension `.md`.

Multiple documents may also be specified using `DocMakerTask(md1,md2,...)`. `DocMakerTask()` starts with no documents.

`plan("doc") = DocMakerTask(md)` adds the documentation task to the build plan under the name `doc`.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `md`:arrow_right: | Markdown document(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| :arrow_right:`t` | documentation build task | `DocMakerTask` | |

### Options

`DocMakerTask(...,"Root",r)` sets the root folder for shared resources. It must be a common ancestor of the Markdown source folders.

`DocMakerTask(...,"Theme",t)` sets the page theme.

`DocMakerTask(...,"MathMode",m)` controls math recognition and rendering.

`DocMakerTask(...,"Syntax",sh)` controls code syntax highlighting.

`DocMakerTask(...,"Stylesheets",css)` includes the stylesheet(s) `css`. Files must have the extension `.css`.

`DocMakerTask(...,"Scripts",js)` includes the script(s) `js`. Files must have the extension `.js`.

See [`docconvert`](docconvert.md) for more details of conversion options.

`DocMakerTask(...,"Level",n)` sets the batching level for running examples. :test_tube:

`DocMakerTask(...,"FigureSize",s)` sets the default figure size.

`DocMakerTask(...,"FigureTheme",f)` sets the figure theme.

See [`docrun`](docrun.md) for more details of execution options.

You can also set writable properties inherited from [`matlab.buildtool.Task`](https://www.mathworks.com/help/matlab/ref/matlab.buildtool.task-class.html) as constructor options.

## Properties

You can set the constructor options as properties after construction.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `MarkdownFiles` | Markdown document(s) :lock: | [`FileCollection`][filecollection] | |
| `Root` | root folder for shared resources, as an absolute or relative path | string | |
| `Theme` | page theme: `light`, `dark`, or `auto`; default is `auto` | string | |
| `MathMode` | math recognition and rendering: `off`, `plain`, or `typeset`; default is `off` | string | |
| `Syntax` | syntax highlighting: `on` or `off`; default is `on` | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| `Stylesheets` | CSS stylesheet(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) | string(s) | |
| `Scripts` | JavaScript script(s), as absolute or relative path(s); wildcards are [supported](https://www.mathworks.com/help/matlab/ref/dir.html#bsnswnx-1-name) :test_tube: | string(s) | |
| `Level` | batching level, from 0 to 7; default is 0 :test_tube: | double | |
| `FigureSize` | default figure size `[width height]` in default figure `Units` | double | |
| `FigureTheme` | figure theme passed to `docrun` as `Theme`: `none`, `light`, `dark`, or `auto`; default is `none` | string or [theme](https://www.mathworks.com/help/matlab/ref/theme.html) | |
| `HTMLFiles` | HTML document(s), each beside its Markdown source :lock: | [`FileCollection`][filecollection] | |
| `Resources` | shared resources folder `resources` in `Root` :lock: | [`FileCollection`][filecollection] | |
| `XMLFiles` | index files `info.xml` and `helptoc.xml` in `Root` :lock: | [`FileCollection`][filecollection] | |
| `SearchIndex` | search database folder `Root/helpsearch-v*` :lock: | [`FileCollection`][filecollection] | |

Additional properties `Name`, `Description`, `Dependencies`, `Actions`, `Inputs`, `Outputs`, `DisableIncremental`, and `DisableOutputCache` are inherited from [`matlab.buildtool.Task`](https://www.mathworks.com/help/matlab/ref/matlab.buildtool.task-class.html).

[filecollection]: https://www.mathworks.com/help/matlab/ref/matlab.buildtool.io.filecollection-class.html

### Root selection

Set `RootMode` after construction to control root selection. With `"auto"` (default), `Root` is the lowest common ancestor of the Markdown source folders. Setting `Root` switches `RootMode` to `"manual"`. You can also set `RootMode` to `"manual"` to keep the current root, or set it to `"auto"` to restore automatic selection.

### Incremental builds

MATLAB Build Tool can skip tasks whose inputs and outputs are unchanged since the last successful run.

The task tracks the Markdown source files and build options as inputs. The hidden `TocFile` property tracks `helptoc.md` in `Root` as an additional input. The build tool monitors the expected outputs listed above.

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

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2027
