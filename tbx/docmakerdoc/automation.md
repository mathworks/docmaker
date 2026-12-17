# Build automation :factory:

You can automate documentation generation as part of toolbox publishing using projects, source control integration, and (from R2022b) the [MATLAB Build Tool](https://www.mathworks.com/help/matlab/matlab_prog/overview-of-matlab-build-tool.html).

Here we set out an example using DocMaker itself. You can adapt this example to your needs.

## Provisioning DocMaker

You should install DocMaker in both the developer and automation environments.

A basic option is to script installation from a known location at project startup. The latest installer is available at:

```
https://github.com/mathworks/docmaker/releases/latest/download/MATLAB_DocMaker.mltbx
```

For specific versions, replace `latest` with the version tag, e.g. `v1.0.0` for version 1.0.0. You can download the installer using [`websave`](https://www.mathworks.com/help/matlab/ref/websave.html), and then install the toolbox using [`matlab.addons.install`](https://www.mathworks.com/help/matlab/ref/matlab.addons.install.html).

A better option is to use a package manager such as [MATLAB Package Manager](https://www.mathworks.com/help/matlab/share-and-distribute-software.html) (with MATLAB, from R2026b) or [Package Jockey](https://insidelabs-git.mathworks.com/dsampson/pj) (from [MathWorks Consulting](https://www.mathworks.com/consulting/), from R2021b).

Check that DocMaker is available using `ver`.

```matlab
s = ver("docmaker")
```

DocMaker converts Markdown locally using bundled [cmark-gfm](https://github.com/github/cmark-gfm) and [gemoji](https://github.com/github/gemoji), so network access is not required. See [Markdown conversion](conversion.md) for platform details.

The published DocMaker toolbox includes the platform-specific MEX binaries for Windows x64, Linux x86-64, Intel macOS, and Apple Silicon macOS.

## Organizing files

You should organize your toolbox project files, separating code, documentation, tests, releases, etc. into folders. For DocMaker, this looks like:

```text
docmaker/
├── tbx/
│   ├── docmaker/
│   └── docmakerdoc/
├── tests/
├── releases/
├── .gitignore
├── buildfile.m
├── docmaker.prj
└── README.md
```

`docmaker.prj` is the MATLAB project file. `tbx` is the toolbox root folder -- the folder containing the shipping files -- with code in `docmaker`, and documentation in `docmakerdoc`.

Track your files with Git. Only DocMaker *source* artifacts (`*.md`, `*.m`) should be tracked. You can exclude *generated* artifacts via `.gitignore` entries:

```
tbx/docmakerdoc/**/*.html
tbx/docmakerdoc/info.xml
tbx/docmakerdoc/helptoc.xml
tbx/docmakerdoc/custom_toolbox.json
tbx/docmakerdoc/resources
tbx/docmakerdoc/helpsearch-v*
```

### Alternative layout

Some authors prefer to separate documentation input from output. This looks like:

```text
docmaker/
├── doc/
└── tbx/
    ├── docmaker/
    └── docmakerdoc/
```

with Markdown documents in `doc` and generated HTML documents, index files and other resources in `tbx/docmakerdoc`. Since DocMaker generates output in place, the output needs to be moved to the shipping folder as a second step.

## Generating documentation

The following examples require MATLAB R2023a or later for build task `Inputs` and `Outputs` and incremental builds.

Create a build task `docTask` to generate the documentation. The input is the documentation root folder. The outputs are the HTML documents, resources folder, index files, and search database folder generated.

```matlab
plan("doc").Inputs = doc; % source folder, /tbx/docmakerdoc
plan("doc").Outputs = [fullfile(doc,"**","*.html"), ... % output HTML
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

end 
```

The task will be skipped if the input and output have not changed since the last successful run. Furthermore `buildtool clean` will remove generated artifacts, without the need to call `docdelete` explicitly.

In MATLAB R2025a or later, you can use the provided [`DocMakerTask`](DocMakerTask.md) to simplify this process, without the need to write a task function. This task works in the same way as the steps above.

```matlab
md = fullfile( doc, "**", "*.md" ); % Markdown documents
plan("doc") = DocMakerTask( md ); 
```

The `DocMakerTask` accepts the same input arguments as [`docconvert`](docconvert.md) and [`docrun`](docrun.md), e.g.,

```matlab
plan("doc") = DocMakerTask( md, ...
    "Theme", "light", ...
    "FigureTheme", "light", ...
    "FigureSize", [600, 400] ); 
```
The task outputs (HTML and XML files, resources, and search index) are assigned automatically to enable incremental builds.

### Alternative layout

If you separate documentation input from output, you need a build task whose input is the source folder and output is the destination folder.

```matlab
docin = fullfile(plan.RootFolder,"doc");
docout = fullfile(plan.RootFolder,"tbx","docmakerdoc");
plan("doc").Inputs = docin; % source folder, /doc
plan("doc").Outputs = docout; % destination folder, /tbx/docmakerdoc 
```

Add `docin` to your MATLAB project path so MATLAB can discover the generated `info.xml` when creating the search database. The build task begins as before, and then moves the generated artifacts.

```matlab
function docTask(c)

docin = c.Task.Inputs.Path; % source folder
docout = c.Task.Outputs.Path; % destination folder
md = fullfile(docin,"**","*.md"); % Markdown documents
[html,res] = docconvert(md); % convert to HTML
docrun(html) % run code and insert output
[xml,db] = docindex(docin); % index before moving the generated files

artifacts = [html; string(res); xml; db];
relative = extractAfter(artifacts,docin + filesep);
for ii = 1:numel(artifacts)
    destination = fullfile(docout,fileparts(relative(ii)));
    if ~isfolder(destination)
        mkdir(destination)
    end
    movefile(artifacts(ii),destination,"f")
end

end 
```

The paths assigned to `docin` and `docout` are absolute. Index the generated pages in `docin` before moving them. Since [`movefile`](https://www.mathworks.com/help/matlab/ref/movefile.html) is not vectorized, the loop moves each artifact into its corresponding destination folder, creating missing parent directories. This preserves nested page paths and their relative links to resources. The `"f"` option allows existing generated files to be replaced on subsequent builds.

## Packaging the toolbox

In MATLAB R2023a or later, use [`packageToolbox`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.packagetoolbox.html) with [`ToolboxOptions`](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.toolboxoptions.html) to package the toolbox. If your documentation source is located under the toolbox root then you may wish to remove the source from the list of packaged files.

The following example runs from the project root, where `tbx` is the shipping folder. Replace the illustrative UUID with a unique identifier for your toolbox and keep that identifier unchanged between releases.

```matlab
id = "b8d06032-5f73-45f7-b9e1-cd2f4a7cb4d2"; % persistent toolbox identifier
o = matlab.addons.toolbox.ToolboxOptions("tbx",id);
o.ToolboxFiles(endsWith(o.ToolboxFiles,".md")) = []; % remove Markdown documents
```

___

[home](index.md) :house: | [convert](docconvert.md) :arrow_right: | [run](docrun.md) :runner: | [index](docindex.md) :scroll: | [delete](docdelete.md) :recycle: | [build](automation.md) :factory: | [math](math.md) :1234: | [about](about.md) :hatching_chick: | :copyright: [MathWorks](https://www.mathworks.com/services/consulting.html) 2024-2026
