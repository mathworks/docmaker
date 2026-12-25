classdef DocMakerTask < matlab.buildtool.Task
    %DocMakerTask  Custom build task for generating documentation
    %
    %   t = DocMakerTask(md) creates a documentation generation task for
    %   the Markdown document(s) md. Specify md as one or more strings
    %   containing absolute or relative paths, which may include wildcards.
    %
    %   Multiple documents may also be specified using
    %   DocMakerTask(md1,md2,...).
    %
    %   See also: docconvert, docrun, docindex

    %   Copyright 2026 The MathWorks, Inc.

    properties
        % Documentation theme.
        Theme(1, 1) string {mustBeMember( ...
            Theme, ["light", "dark", "auto"] )} = "auto"
        % Stylesheets to include.
        Stylesheets(1, :) string {mustBeFile}
        % Scripts to include.
        Scripts(1, :) string {mustBeFile}
        % Root folder for publishing.
        Root(1, :) string {mustBeFolder, mustBeScalarOrEmpty}
        % Math handling mode.
        MathMode(1, 1) string {mustBeMember( ...
            MathMode, ["off", "plain", "typeset"] )} = "off"
        % Batching level.
        Level(1, 1) double {mustBeInteger, ...
            mustBeInRange( Level, 0, 7 )} = 0
        % Figure theme.
        FigureTheme {docmaker.mustBeTheme( FigureTheme )} = "none"
        % Figure size.
        FigureSize(1, 2) double {mustBePositive, mustBeReal, mustBeFinite} = ...
            docmaker.getDefaultFigureSize()
    end % properties

    properties ( TaskInput )
        % Documentation files in Markdown format.
        MarkdownFiles(1, :) matlab.buildtool.io.FileCollection
    end % properties ( TaskInput )

    properties ( TaskOutput )
        % Documentation files in HTML format.
        HTMLFiles(1, :) matlab.buildtool.io.FileCollection
        % Index files (info.xml and helptoc.xml).
        XMLFiles(1, :) matlab.buildtool.io.FileCollection
        % Documentation resources folder.
        Resources(1, :) matlab.buildtool.io.FileCollection
        % Documentation search index.
        SearchIndex(1, :) matlab.buildtool.io.FileCollection
    end % properties ( TaskOutput )

    methods

        function task = DocMakerTask( markdownFiles, namedArgs )
            %DocMakerTask  Construct the DocMaker build task
            %
            %   task = DocMakerTask(markdownFiles,Name=Value) constructs a
            %   task that generates documentation from Markdown files.

            arguments ( Repeating )
                markdownFiles
            end

            arguments
                namedArgs.?DocMakerTask
            end

            % Assign the markdown files (the task input).
            task.MarkdownFiles = [markdownFiles{:}];

            % Apply configuration before deriving the task outputs.
            task.Description = ...
                "Generate toolbox documentation using DocMaker";
            outputs = ["HTMLFiles", "XMLFiles", ...
                "Resources", "SearchIndex"];

            % First assign the non-output task properties.
            props = string( fieldnames( namedArgs ).' );
            for prop = props(~ismember( props, outputs ))
                task.(prop) = namedArgs.(prop);
            end % for

            % Derive the task outputs.

            % HTML files.
            tMd = docmaker.dir( task.MarkdownFiles.paths() );
            fHtml = fullfile( tMd.folder, tMd.name + ".html" );
            task.HTMLFiles = fHtml;

            % Root folder.
            pRoot = resolveRoot( tMd.folder, task.Root );

            % XML files.
            task.XMLFiles = fullfile( pRoot, ["info.xml", "helptoc.xml"] );

            % Resources folder.
            task.Resources = fullfile( pRoot, "resources" );

            % Search index.
            task.SearchIndex = fullfile( pRoot, "helpsearch-v*" );

            % Explicit output declarations override the derived defaults.
            for prop = props(ismember( props, outputs ))
                task.(prop) = namedArgs.(prop);
            end % for

        end % constructor

    end % methods

    methods ( TaskAction )

        function buildDoc( task, ~ )
            %buildDoc  Build the toolbox documentation
            %
            %   buildDoc(task,context) converts, runs, and indexes the
            %   task's Markdown documentation.
            %
            % * Convert Markdown documents to HTML
            % * Run MATLAB code in HTML documents and insert output
            % * Create info.xml and helptoc.xml from helptoc.md

            % Prepare docconvert argument list.
            tMd = docmaker.dir( task.MarkdownFiles.paths() );
            pRoot = resolveRoot( tMd.folder, task.Root );
            convertArgs = {};
            if ~isempty( task.Stylesheets )
                convertArgs = {"Stylesheets", task.Stylesheets};
            end % if

            if ~isempty( task.Scripts )
                convertArgs = [convertArgs, {"Scripts", task.Scripts}];
            end % if

            % Convert Markdown to HTML.
            fHtml = docconvert( task.MarkdownFiles.paths(), ...
                "Root", pRoot, ...
                "Theme", task.Theme, ...
                "MathMode", task.MathMode, ...
                convertArgs{:} );
            fprintf( 1, "** Converted Markdown doc to HTML\n" )

            % Execute MATLAB code and insert output into the HTML.
            docrun( fHtml, ...
                "Level", task.Level, ...
                "Theme", task.FigureTheme, ...
                "FigureSize", task.FigureSize )
            fprintf( 1, "** Inserted MATLAB output into doc\n" )

            % Build the documentation search index.
            docindex( pRoot )
            fprintf( 1, "** Indexed doc\n" )

        end % buildDoc

    end % methods ( TaskAction )

end % classdef

function pRoot = resolveRoot( folders, configuredRoot )
%resolveRoot  Resolve the publishing root using docconvert's rules

arguments ( Input )
    folders(:, 1) string
    configuredRoot(1, :) string {mustBeFolder, mustBeScalarOrEmpty}
end

arguments ( Output )
    pRoot(1, 1) string
end

if ~isempty( configuredRoot )
    [~, aRoot] = fileattrib( configuredRoot ); %#ok<FILEATTRIB>
    pRoot = string( aRoot.Name );
    assert( docmaker.superfolder( pRoot, folders ) == pRoot, ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", pRoot )
else
    pRoot = docmaker.superfolder( folders );
end % if

end % resolveRoot
