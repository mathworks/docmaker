# CI workflows

GitHub Actions selects tests, toolbox packaging, or a GitHub release based on the event or the mode selected in Actions. See [docmaker-ci.yml](docmaker-ci.yml) for the workflow definition.

## Modes and triggers

| Mode or event | Trigger | Work performed |
| --- | --- | --- |
| `test-mini` | Pull requests not targeting `master`, pushes to `master`, or manual selection | Builds and tests the Linux MEX with the latest MATLAB on Ubuntu 24.04. |
| Pull request targeting `master` | Pull request | Runs native MEX tests on Linux, Windows, and Apple Silicon macOS, plus the Linux compatibility tests. Skips Intel macOS. |
| `test-full` | Manual selection | Runs native MEX tests on all four platforms, including Intel macOS, plus the Linux compatibility tests. |
| `package` | Manual selection | Builds the toolbox and uploads the `mltbx` workflow artifact. |
| `draft` | Manual selection | Uploads the `mltbx` artifact and creates a GitHub draft release with the toolbox attached. |
| Release tag push | Push of a `v*` tag | Validates the tag, uploads the `mltbx` artifact, and publishes the toolbox as a GitHub Release. |

Select the ref and mode in the GitHub Actions UI for a manual run. GitHub exposes manual dispatch once the workflow is on the default branch (`master`).

A new run for a pull request cancels the previous run for that pull request. Separate pull requests, manual runs, pushes to `master`, and release tag runs can proceed independently.

## Test coverage

Two JavaScript test jobs run on Ubuntu 24.04 with Node.js 20 on every workflow run. Packaging and publishing require both jobs to pass.

* `test-math-rendering` runs `tests/katex-render.test.cjs` to test KaTeX math rendering.
* `test-code-rendering` runs `tests/highlight-render.test.cjs` to test highlight.js syntax highlighting.

Pull requests targeting `master` run the latest MATLAB on Linux x86-64, Windows x64, and Apple Silicon macOS. Manual `test-full` runs add the `test-macos-intel` job with MATLAB R2025b. After `test-linux-latest` uploads the Linux MEX, `test-linux-releases` reuses that artifact for the compatibility matrix and can run alongside `test-platforms-latest`.

| Compatibility runner | MATLAB releases |
| --- | --- |
| Ubuntu 22.04 | R2021a, R2022b, R2023b |
| Ubuntu 24.04 | R2024b, R2025b |

R2021a runs on Ubuntu 22.04 on a best-effort basis because GitHub no longer hosts runners for Ubuntu 20.04, the newest Ubuntu release officially supported by R2021a.

## Package flow

On manual `package` and `draft` runs and on release tags, the `mex` job builds and tests the Windows, Apple Silicon macOS, and Intel macOS MEX files using [build-mex.yml](build-mex.yml). Packaging waits for all of those jobs, including `buildtool('test')` on Intel macOS with MATLAB R2025b. The package job then stages those artifacts in `tbx/docmaker/+docmaker` on Ubuntu 24.04, builds and tests the Linux MEX, builds the documentation, and packages the toolbox.

MEX artifacts are named `mexa64`, `mexw64`, `mexmaci64`, and `mexmaca64` after their extensions. CI verifies that all four binaries are in `releases/docmaker.mltbx` and uploads it as the `mltbx` artifact with a 14-day retention period. Local builds include the toolbox version in the filename.

## Release notes and publishing

On a tag push, `check-tag` requires an exact `vMAJOR.MINOR.PATCH` tag at a commit reachable from `master`. The package task verifies that the tag version matches the toolbox version. Both draft and published GitHub releases use `docmaker.mltbx`.

Manual `draft` runs derive the release tag and title from the toolbox version in [Contents.m](../../tbx/docmaker/Contents.m). Prerelease and build metadata are included in the draft tag and title. Both release flows select the notes under the matching `## Version MAJOR.MINOR.PATCH` heading in the [changelog](../../tbx/docmakerdoc/changelog.md).

`RELEASE_CHANGELOG` sets the repository-relative changelog path. In GitHub draft and published release notes, the workflow renders inline links to relative Markdown pages as plain text. The packaged documentation uses the original links from the changelog.

## Release-readiness checklist

* Run `test-full` on the intended release ref and confirm that the four native platform jobs and the configured Linux compatibility jobs pass.
* Check the version in `Contents.m` and the matching `## Version MAJOR.MINOR.PATCH` changelog heading. Review the release notes, migration guidance, and links.
* For a published release, use a `vMAJOR.MINOR.PATCH` tag that points to a commit reachable from `master`.
* Confirm that CI's automated four-MEX package check passed. Manually inspect the archive for the runtime assets, fonts, generated documentation, and license notices.
* Check KaTeX math rendering and local font loading on root and nested pages in a browser and in the MATLAB Help Browser with network access disabled.
* Check syntax highlighting on root and nested pages in both viewers with network access disabled. Verify that the code is readable in light and dark themes.
