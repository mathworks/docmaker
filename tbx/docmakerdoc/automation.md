# Build automation :factory:

You can automate documentation generation as part of toolbox publishing using projects, source control integration, and (from R2022b) the [MATLAB Build Tool](https://www.mathworks.com/help/matlab/matlab_prog/overview-of-matlab-build-tool.html).

## Installing DocMaker

Install DocMaker wherever you build the documentation, including on developer machines and in CI.

To install DocMaker at project startup, script the download and installation. The latest installer is available at

```
https://github.com/mathworks/docmaker/releases/latest/download/docmaker.mltbx
```

To pin a release, use its tag in the download URL. For `v0.10.0`, use

```
https://github.com/mathworks/docmaker/releases/download/v0.10.0/docmaker.mltbx
```

You can download the installer using [`websave`](https://www.mathworks.com/help/matlab/ref/websave.html), and then install the toolbox using [`matlab.addons.install`](https://www.mathworks.com/help/matlab/ref/matlab.addons.install.html).

If your environment already uses a package manager, use it to install DocMaker. Options include [MATLAB Package Manager](https://www.mathworks.com/help/matlab/share-and-distribute-software.html) (with MATLAB, from R2026b) and [Package Jockey](https://insidelabs-git.mathworks.com/dsampson/pj) (from [MathWorks Consulting](https://www.mathworks.com/consulting/), from R2021b).

Check that DocMaker is available using `ver`.

```matlab
s = ver("docmaker")
```

DocMaker converts Markdown locally using bundled [cmark-gfm](https://github.com/github/cmark-gfm) and [gemoji](https://github.com/github/gemoji), so network access is not required.

The published DocMaker toolbox includes the platform-specific MEX binaries for Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS.

## Organizing files

You should organize your toolbox project files, separating code, documentation, tests, releases, etc. into folders. For a fictional XYZ Toolbox, laid out like DocMaker, this could look like:

```text
xyz/
├── tbx/
│   ├── xyz/
│   └── xyzdoc/
├── tests/
├── releases/
├── .gitignore
├── buildfile.m
├── xyz.prj
└── README.md
```

`xyz.prj` is the MATLAB project file. `tbx` is the toolbox root folder -- the folder containing the shipping files -- with code in `xyz`, and documentation in `xyzdoc`.

Track your files with Git. Only *source* artifacts (`*.md`, `*.m`) should be tracked. You can exclude *generated* artifacts via `.gitignore` entries:

```
tbx/xyzdoc/**/*.html
tbx/xyzdoc/info.xml
tbx/xyzdoc/helptoc.xml
tbx/xyzdoc/custom_toolbox.json
tbx/xyzdoc/resources
tbx/xyzdoc/helpsearch-v*
```

## Generating documentation

Add `tbx/xyzdoc` to your MATLAB project path so MATLAB can find `info.xml` when building the search database. Put your table of contents, [`helptoc.md`](helptoc.md), in that folder.

### DocMakerTask (R2025a and later)

Add the provided [`DocMakerTask`](DocMakerTask.md) to your build plan.

```matlab
doc = fullfile(plan.RootFolder,"tbx","xyzdoc"); % doc folder
md = fullfile(doc,"**","*.md"); % Markdown documents
plan("doc") = DocMakerTask(md); 
```

`DocMakerTask` accepts the same input arguments as [`docconvert`](docconvert.md) and [`docrun`](docrun.md). You can specify the page theme, figure theme, and figure size when you add the task.

```matlab
plan("doc") = DocMakerTask(md,"Theme","light","FigureTheme","light","FigureSize",[600 400]); 
```

### Custom incremental task (R2023a and later)

Use a custom task on R2023a through R2024b or to control each build step. In `buildfile`, `buildplan(localfunctions)` registers the local function `docTask` as the task `"doc"`. Declare its Markdown inputs and generated outputs in the build plan.

```matlab
plan = buildplan(localfunctions);
doc = fullfile(plan.RootFolder,"tbx","xyzdoc"); % doc folder
plan("doc").Inputs = fullfile(doc,"**","*.md"); % input Markdown
plan("doc").Outputs = [...
    fullfile(doc,"**","*.html"), ... % output HTML
    fullfile(doc,"resources"), ... % stylesheets and scripts
    fullfile(doc,"*.xml"), ... % index files
    fullfile(doc,"helpsearch-v*")]; % search database folder 
```

The task function calls `docconvert`, `docrun` and `docindex` in turn:

```matlab
function docTask(c)

doc = fullfile(c.Plan.RootFolder,"tbx","xyzdoc"); % doc folder
md = paths(c.Task.Inputs); % input Markdown files
html = docconvert(md); % convert to HTML
docrun(html) % run code and insert output
docindex(doc) % index

end % docTask 
```

The task is skipped if its inputs and outputs have not changed since the last successful run. From R2023b, you can also set up a `CleanTask` so that `buildtool clean` removes the generated artifacts without calling `docdelete`.

## Packaging the toolbox

In R2023a or later, use [`packageToolbox`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.packagetoolbox.html) with [`ToolboxOptions`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.toolboxoptions.html) to package the toolbox.

The following example runs from the project root, where `tbx` is the shipping folder. It excludes all files ending in `.md`. Use a unique identifier for your toolbox and keep that identifier unchanged between releases.

```matlab
o = matlab.addons.toolbox.ToolboxOptions("tbx",id); % id is the toolbox identifier
o.ToolboxFiles(endsWith(o.ToolboxFiles,".md")) = []; % remove sources
matlab.addons.toolbox.packageToolbox(o); 
```

## Alternative layout

Some authors prefer to separate documentation input from output. This looks like:

```text
xyz/
├── doc/
└── tbx/
    ├── xyz/
    └── xyzdoc/
```

with Markdown documents in `doc` and generated HTML documents, index files and other resources in `tbx/xyzdoc`. Since DocMaker generates output in place, the output needs to be moved to the shipping folder as a second step.

Set the build task's input to the source folder and its output to the destination folder.

```matlab
docin = fullfile(plan.RootFolder,"doc");
docout = fullfile(plan.RootFolder,"tbx","xyzdoc");
plan("doc").Inputs = docin; % source folder, /doc
plan("doc").Outputs = docout; % destination folder, /tbx/xyzdoc 
```

Add `docin` to your MATLAB project path so MATLAB can discover the generated `info.xml` when creating the search database. The build task begins as before, and then moves the generated artifacts.

```matlab
function docTask(c)

docin = c.Task.Inputs.Path; % source folder
docout = c.Task.Outputs.Path; % destination folder

% Convert, run, and index
md = fullfile(docin,"**","*.md"); % Markdown documents
[html,res] = docconvert(md);
docrun(html)
[xml,db] = docindex(docin);

% Move
for ii = 1:numel(html), move(html(ii)), end % move html files
movefile(res,docout,"f") % move resources folder
for jj = 1:numel(xml), move(xml(jj)), end % move index files
movefile(db,docout,"f") % move search database folder

    function move(fin)
        fout = fullfile(docout,extractAfter(fin,docin)); % output file
        pout = fileparts(fout); % output folder
        if ~isfolder(pout), mkdir(pout); end % create if necessary
        movefile(fin,fout,"f") % move
    end % move

end % docTask 
```

Generate and index the documentation in `doc`, then move the output to `tbx/xyzdoc`, preserving its folder structure. The `"f"` option lets subsequent builds replace files with the same names.

If your pages reference local assets such as images, copy them to `tbx/xyzdoc` at the same relative paths. After renaming or deleting a Markdown page, remove its old HTML from `tbx/xyzdoc` before packaging.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [syntax](syntax.md) :art: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
