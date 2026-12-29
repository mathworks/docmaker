# Contributing

>_If you believe you have discovered a security vulnerability, please **do not** open an issue or make a pull request. Follow the instructions in the [SECURITY.md](SECURITY.md) file in this repository._

Thank you for your interest in contributing to a MathWorks repository! We encourage contributions large and small to this repository.

**Contributions do not have to be code!** If you see a way to explain things more clearly or a great example of how to use something, please contribute it (or a link to your content). We welcome issues even if you don't code the solution. We also welcome pull requests to resolve issues that we haven't gotten to yet!

## How to contribute

* **Open an issue:** Start by [creating an issue](https://docs.github.com/en/issues/tracking-your-work-with-issues/creating-an-issue) in the repository that you're interested in. That will start a conversation with the maintainer. When you are creating a bug report, please include as many details as possible. Please remember that other people do not have your background or understanding of the issue; make sure you are clear and complete in your description.
* **Work in your own public fork:** If you choose to make a contribution, you should [fork the repository](https://docs.github.com/en/get-started/quickstart/fork-a-repo). This creates an editable copy on GitHub where you can write, test, and refine your changes. We suggest that you keep your changes small and focused on the issue you submitted.
* **Sign a Contributor License Agreement (CLA):** We require that all outside contributors sign a [CLA](https://en.wikipedia.org/wiki/Contributor_License_Agreement) before we can accept your contribution. When you create a pull request (see below), we'll reach out to you if you do not already have one on file. Essentially, the CLA gives us permission to publish your contribution as part of the repository.
* **Make a pull request:** "[Pull Request](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-pull-requests/about-pull-requests)" is a confusing term, but it means exactly what it says: You're requesting that the maintainers of the repository pull your changes in. If you don't have a CLA on file, we'll reach out to you. Your contribution will be reviewed, and we may ask you to revise your pull request based on our feedback. Once everyone is satisfied, we'll merge your pull request into the repository.

## Repository structure

- `tbx/docmaker/` contains the toolbox code.
- `tbx/docmakerdoc/` contains the Markdown source for the toolbox documentation, which DocMaker builds.
- `src/` contains DocMaker's MEX wrapper and Markdown extensions.
- `ext/` contains the pinned cmark-gfm and gemoji submodules.
- `tests/` contains the MATLAB and JavaScript tests.
- `releases/` holds local packages built with `buildtool package`. Published toolboxes are available on [GitHub Releases](https://github.com/mathworks/docmaker/releases).

## Development setup

Use MATLAB R2025a or later to run this repository's [build tasks](https://www.mathworks.com/help/matlab/matlab_prog/overview-of-matlab-build-tool.html). The build plan uses `DocMakerTask`. Use a MATLAB-supported C compiler to build the MEX file. Keep toolbox code compatible with MATLAB R2021a and later.

After cloning your fork, initialize the cmark-gfm and gemoji submodules from the repository root.

```sh
git submodule update --init --recursive
```

From the same folder in MATLAB, open the project and configure the compiler.

```matlab
openProject("docmaker.prj")
mex -setup C
```

## Build and test

Run `buildtool` tasks in MATLAB from the repository root.

* `check` checks code issues and project configuration.
* `mex` generates cmark-gfm version and emoji sources, then builds the MEX file for the current MATLAB platform.
* `test` runs the toolbox unit tests after `check` and `mex`.
* `doc` generates DocMaker's own documentation and exercises the toolbox.
* `package` runs `test` and `doc`, then builds the `.mltbx` package.
* `clean` removes generated build artifacts.

Run `buildtool mex` to build just the converter. The task generates `build/cmark-gfm/cmark-gfm_version.h` and `build/cmark-gfm/emoji_map.c`, then compiles the bundled cmark-gfm sources into `tbx/docmaker/+docmaker/cmarkmd2html.<mexext>`.

Run `buildtool test` for the local MATLAB checks and unit tests. For a clean rebuild, run these commands in order.

```matlab
buildtool clean
buildtool test
```

### Math rendering

Process the [math playground](demo/math.md) with `docconvert` using each `MathMode` value and open the results in a browser. The following command generates the typeset version.

```matlab
docconvert("demo/math.md","MathMode","typeset")
```

Check the results against the documented expectations and verify that the local resources load with network access disabled.

Run the KaTeX tests from the repository root with Node.js 20 or later. [Node.js downloads](https://nodejs.org/en/download)

```sh
node --test tests/katex-render.test.cjs
```

### Code rendering

Convert the elements demo with highlighting enabled, then open the HTML with network access disabled. Check MATLAB token colours in the light and dark themes. Repeat with `Syntax="off"` and check that the code displays as plain text. [Elements demo](demo/elements.md)

Run the highlight.js tests from the repository root with Node.js 20 or later.

```sh
node --test tests/highlight-render.test.cjs
```

## CI and releases

Find workflow triggers, the test matrix, packaging, and the release-readiness checklist in the [CI guide](.github/workflows/docmaker-ci.md).

## Guidelines

* You should not have any warnings or errors in the [code analyzer report](http://www.mathworks.com/help/matlab/matlab_prog/matlab-code-analyzer-report.html)
* [Loren Shure's blog](https://blogs.mathworks.com/loren) has [great advice on improving your MATLAB code](https://blogs.mathworks.com/loren/category/best-practice/)
* We adhere to the [CommonMark](https://commonmark.org/) specification where it does not conflict with GitHub rendering. An optional editor extension such as [markdownlint](https://github.com/DavidAnson/markdownlint) can highlight Markdown issues as you edit.

### Error identifiers

Use the standard `docmaker:` prefix and one of these identifiers for errors and warnings.

* `InvalidValue`
* `NotFound`
* `OperationFailed`
* `PermissionDenied`
* `Unavailable`

### File handling

Use these prefixes for variables that hold paths, path components, and listings. See [`docmaker.dir`](tbx/docmaker/+docmaker/dir.m) for the listing columns.

| Prefix | Meaning | Example | `docmaker.dir` column |
| --- | --- | --- | --- |
| `f` | File path including the name and any extension | `fHtml` | `file` |
| `p` | Folder path | `pRoot` | `folder` |
| `n` | Name without a folder path | `nCss` | `name` |
| `e` | Extension including the leading dot, or an empty string when absent | `eCss` | `extension` |
| `m` | Modification date as text | `mFile` | `date` |
| `b` | Size in bytes | `bFile` | `bytes` |
| `d` | Logical flag that is true for folders | `dFolder` | `isdir` |
| `q` | Listing query, such as a literal path or wildcard pattern | `q` | — |
| `r` | Relative path from a known folder | `rCss` | — |
| `t` | Table returned by `docmaker.dir` | `tMd` | — |
| `s` | Structure array returned by MATLAB’s built-in `dir` | `sDb` | — |

The `file` column holds full paths for both files and folders. Use `tMd.file(~tMd.isdir)` to select file paths. `docmaker.dir` splits each filename into `name` and `extension`. MATLAB’s built-in `dir` keeps the extension in `name`.

## Updating bundled dependencies

The parent repository pins the cmark-gfm and gemoji submodule commits. Use this checklist for bundled dependency updates.

* Select an explicit upstream release and review the submodule commits or bundled asset versions.
* Review upstream security advisories, especially the [KaTeX advisories](https://github.com/KaTeX/KaTeX/security/advisories), and record the versions and findings.
* Verify that the KaTeX adapter retains `trust: false`, `maxExpand: 1000`, and `maxSize: 20`.
* Keep DocMaker integration changes in `src/` and update `ext/cmark-gfm` and `ext/gemoji` by advancing their submodule commits.
* Review license notices, then rebuild and test the affected components.

**Again, thanks for contributing, and we look forward to your issues and pull requests!**
