# docindex :scroll:

Create documentation index files

## Syntax

`docindex(r)` creates indexes in the documentation root folder `r`, based on the table of contents `helptoc.md`. Relative paths are permitted.

The index files created are `info.xml` and `helptoc.xml`, and the search database folder is `helpsearch-v4` (or similar).

`[xml,db] = docindex(...)` returns the absolute paths to the index files `xml` and the search database `db` created.

| Name | Description | Type | Required |
| :-: | --- | :-: | :-: |
| `r`:arrow_right: | documentation root folder, as an absolute or relative path | string | yes |
| :arrow_right:`xml` | index files created, as absolute paths | strings | |
| :arrow_right:`db` | search database folder created, as an absolute path | string | |

## Examples

```matlab
docindex("mickey/goofy") 
```
indexes documentation in the folder `mickey/goofy`.

## Table of contents

The table of contents `helptoc.md` should contain:

* a level-1 heading `# Heading` with the name of the toolbox
* a nested list of links `* [text](ref.md)` to your Markdown documents

Every list item should have a unique, non-empty link URL. Other content in `helptoc.md` -- including additional links and normal text in list items -- is ignored.

## Generated files and folders

* `info.xml` lets MATLAB find and identify your HTML help files. The first level-1 heading in `helptoc.md` supplies the toolbox name.
* `helptoc.xml` defines the navigation tree in MATLAB Help. The nested list in `helptoc.md` supplies the entries. The link text becomes the label, and `.md` links become `.html` targets.
* `docindex` uses [`builddocsearchdb`](https://www.mathworks.com/help/matlab/ref/builddocsearchdb.html) to build a search database in a folder `helpsearch-v4` (or similar).

See [Display Custom Documentation](https://www.mathworks.com/help/matlab/matlab_prog/display-custom-documentation.html) for details.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [build](automation.md) :factory: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
