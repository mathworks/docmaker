# docdelete :recycle:

Delete generated artifacts

## Syntax

`docdelete(r)` deletes generated artifacts in the documentation root folder `r`.

`docdelete(r,Force=true)` deletes every `.html` file under `r`, including hand-authored pages and files with mixed-case extensions. `Force` defaults to `false`.

`[files,folders] = docdelete(...)` returns the names of the files and folders deleted.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `r`:arrow_right: | documentation root folder, as an absolute or relative path | string | yes |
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

## Details

The deletion consists of 4 steps:
1. Delete HTML documents corresponding to Markdown documents
2. Delete the resources subfolder, `resources`, containing stylesheets and scripts
3. Delete the index files `info.xml` and `helptoc.xml`
4. Delete the search database subfolder, `helpsearch-v4` (or similar)

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
