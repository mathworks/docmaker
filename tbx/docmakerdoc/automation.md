# Build automation :factory:

You can automate documentation generation as part of toolbox publishing using projects, source control integration, and (from R2022b) the [MATLAB Build Tool](https://www.mathworks.com/help/matlab/matlab_prog/overview-of-matlab-build-tool.html).

## Provisioning DocMaker

You should install DocMaker in both the developer and automation environments.

A basic option is to script installation from a known location at project startup. The *latest* installer is available at:

```
https://github.com/mathworks/docmaker/releases/latest/download/MATLAB_DocMaker.mltbx
```

To pin a *specific release*, use its tag in the download URL. (Note that `download` *precedes* the tag.) The URL for `v0.9.0` is:

```
https://github.com/mathworks/docmaker/releases/download/v0.9.0/MATLAB_DocMaker.mltbx
```

You can download the installer using [`websave`](https://www.mathworks.com/help/matlab/ref/websave.html), and then install the toolbox using [`matlab.addons.install`](https://www.mathworks.com/help/matlab/ref/matlab.addons.install.html).

A better option is to use a package manager such as [MATLAB Package Manager](https://www.mathworks.com/help/matlab/share-and-distribute-software.html) (with MATLAB, from R2026b) or [Package Jockey](https://insidelabs-git.mathworks.com/dsampson/pj) (from [MathWorks Consulting](https://www.mathworks.com/consulting/), from R2021b).

Check that DocMaker is available using `ver`.

```matlab
s = ver("docmaker")
```

DocMaker converts Markdown locally using bundled [cmark-gfm](https://github.com/github/cmark-gfm) and [gemoji](https://github.com/github/gemoji), so network access is not required. See [Markdown conversion](conversion.md) for platform details.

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

The following examples require MATLAB R2023a or later for build task `Inputs` and `Outputs` and incremental builds.

Create a build task `docTask` to generate the documentation. The input is the documentation root folder. The outputs are the HTML documents, resources folder, index files, and search database folder generated.

```matlab
plan("doc").Inputs = doc; % source folder, /tbx/xyzdoc
plan("doc").Outputs = [...
    fullfile(doc,"**","*.html"), ... % output HTML
    fullfile(doc,"resources"), ... % stylesheets and scripts
    fullfile(doc,"*.xml"), ... % index files
    fullfile(doc,"helpsearch-v*")]; % search database folder 
```

The task calls `docconvert`, `docrun` and `docindex` in turn:

```matlab
function docTask(c)

doc = c.Task.Inputs.Path; % source folder
md = fullfile(doc,"**","*.md"); % Markdown documents
html = docconvert(md); % convert to HTML
docrun(html) % run code and insert output
docindex(doc) % index

end % docTask 
```

The task will be skipped if the input and output have not changed since the last successful run. Furthermore `buildtool clean` will remove generated artifacts, without the need to call `docdelete` explicitly.

In MATLAB R2025a or later, you can use the provided [`DocMakerTask`](DocMakerTask.md) to simplify this process, without the need to write a task function. This task works in the same way as the steps above.

```matlab
md = fullfile(doc,"**","*.md"); % Markdown documents
plan("doc") = DocMakerTask(md); 
```

The `DocMakerTask` accepts the same input arguments as [`docconvert`](docconvert.md) and [`docrun`](docrun.md), e.g.,

```matlab
plan("doc") = DocMakerTask(md,"Theme","light","FigureTheme","light","FigureSize",[600,400]); 
```
The task outputs (HTML and XML files, resources, and search index) are assigned automatically to enable incremental builds.

## Packaging the toolbox

In MATLAB R2023a or later, use [`packageToolbox`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.packagetoolbox.html) with [`ToolboxOptions`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.toolboxoptions.html) to package the toolbox. If your documentation source is located under the toolbox root then you may wish to remove the source from the list of packaged files.

The following example runs from the project root, where `tbx` is the shipping folder. Use a unique identifier for your toolbox and keep that identifier unchanged between releases.

```matlab
o = matlab.addons.toolbox.ToolboxOptions("tbx",id); % id is the toolbox identifier
o.ToolboxFiles(endsWith(o.ToolboxFiles,".md")) = []; % remove Markdown documents 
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

Index the generated pages in `docin` before moving them. Since [`movefile`](https://www.mathworks.com/help/matlab/ref/movefile.html) is not vectorized, the loops call the nested `move` helper for each HTML page and index XML file. The helper uses `docin` and `docout` from `docTask` to preserve relative paths and create missing parent directories. The resources and search database folders are moved into `docout` directly. The `"f"` option allows existing generated files to be replaced on subsequent builds.

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
