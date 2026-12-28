# docindex :scroll:

Create documentation index files

## Syntax

`docindex(r)` creates documentation index files `info.xml` and `helptoc.xml` and the search database `helpsearch-v4` (or similar) in the documentation root folder `r`, using `helptoc.md` as the table of contents.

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
indexes documentation in the folder `mickey/goofy`. Note that this path is *relative*.

```matlab
docindex("C:\daisy\mickey\goofy") 
```
also indexes documentation, this time specified using an *absolute* path.

## Details

### `info.xml` and `helptoc.xml`

`info.xml` enables MATLAB to find and identify your HTML help files. `helptoc.xml` contains the table of contents for your documentation that is displayed in the Contents sidebar of the Help browser. The MATLAB documentation contains [further details](https://www.mathworks.com/help/matlab/matlab_prog/display-custom-documentation.html), that you do not need to know about anymore once you are generating rather than hand-writing these files.

### Table of contents requirements

`helptoc.md` should contain:
* a level-1 heading `# Heading` with the name of the toolbox
* a nested list of links `* [text](ref.md)` to your Markdown documents

For example:

```md
# Ducks Toolbox

* [Getting started](index.md)
  * [Huey](huey.md)
  * [Louie](louie.md)
  * [Dewey](dewey.md)
```

Every list item should have a unique, non-empty link URL. Other content in `helptoc.md` -- including additional links and normal text in list items -- is ignored.

### Steps

The indexing consists of 4 steps:
1. Read `helptoc.md` in the specified folder
2. Create `info.xml` in the specified folder with
   * `<name>` content set to the first level-1 heading `# Heading`
3. Create `helptoc.xml` in the specified folder with
   * nested `<tocitem>`s for each list item `* [text](ref.md)`
   * `<tocitem>` attribute `target` set to the list item link reference, with `.md` links replaced by `.html` equivalents
   * `<tocitem>` content set to the list item link text
4. Run [`builddocsearchdb`](https://www.mathworks.com/help/matlab/ref/builddocsearchdb.html) in the specified folder to build the documentation search database.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
