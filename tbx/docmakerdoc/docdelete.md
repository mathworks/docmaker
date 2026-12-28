# docdelete :recycle:

Delete generated artifacts

## Syntax

`docdelete(r)` deletes generated artifacts in the documentation root folder `r`.

`docdelete(...,"Force",f)` controls which HTML files to delete. With `Force="on"`, all HTML files in `r` and its subfolders are deleted, including orphaned and separately authored files. With `Force="off"`, only HTML files with matching Markdown files are deleted.

`[files,folders] = docdelete(...)` returns the names of the files and folders deleted.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `r`:arrow_right: | documentation root folder, as an absolute or relative path | string | yes |
| `f`:arrow_right: | delete all HTML files (`on`), or only those with matching Markdown files (`off`, default) | [on/off](https://www.mathworks.com/help/matlab/ref/matlab.lang.onoffswitchstate-class.html) | |
| :arrow_right:`files` | file(s) deleted, as absolute path(s) | string(s) | |
| :arrow_right:`folders` | folder(s) deleted, as absolute path(s) | string(s) | |

## Examples

```matlab
docdelete("mickey/goofy") 
```
deletes artifacts in the folder `mickey/goofy`. Note that this path is *relative*.

```matlab
docdelete("C:\daisy\mickey\goofy") 
```
also deletes artifacts, this time specified using an *absolute* path.

```matlab
docdelete("mickey/goofy","Force","on") 
```
deletes all HTML files in `mickey/goofy` and its subfolders, including orphaned and separately authored files.

## Details

The deletion consists of 4 steps:
1. Delete HTML documents with matching Markdown files (or all HTML documents when `Force="on"`)
2. Delete the resources subfolder, `resources`, containing stylesheets and scripts
3. Delete the index files `info.xml` and `helptoc.xml`
4. Delete the search database subfolder, `helpsearch-v4` (or similar)

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
