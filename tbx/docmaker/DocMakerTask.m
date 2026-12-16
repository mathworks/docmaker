classdef DocMakerTask < matlab.buildtool.Task
    %DocMakerTask  Generate toolbox documentation using DocMaker
    %   Markdown conversion uses bundled cmark-gfm and runs offline.
    %
    % See also: docconvert, docrun, docindex
    %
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
            mustBeBetween( Level, 0, 7 )} = 0
        % Figure theme.
        FigureTheme {docmaker.mustBeTheme( FigureTheme )} = "none"
        % Figure size.
        FigureSize(1, 2) double {mustBePositive, mustBeReal} = ...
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
            md = docmaker.dir( task.MarkdownFiles.paths() );
            [~, name] = fileparts( string( {md.name} ) );
            mdFolders = string( {md.folder} );
            html = fullfile( mdFolders, name + ".html" );
            task.HTMLFiles = html;

            % Root folder.
            root = resolveRoot( md, task.Root );

            % XML files.
            task.XMLFiles = fullfile( root, ["info.xml", "helptoc.xml"] );

            % Resources folder.
            task.Resources = fullfile( root, "resources" );

            % Search index.
            task.SearchIndex = fullfile( root, "helpsearch-v*" );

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
            md = docmaker.dir( task.MarkdownFiles.paths() );
            root = resolveRoot( md, task.Root );
            convertArgs = {};
            if ~isempty( task.Stylesheets )
                convertArgs = {"Stylesheets", task.Stylesheets};
            end % if

            if ~isempty( task.Scripts )
                convertArgs = [convertArgs, {"Scripts", task.Scripts}];
            end % if

            % Convert Markdown to HTML.
            html = docconvert( task.MarkdownFiles.paths(), ...
                "Root", root, ...
                "Theme", task.Theme, ...
                "MathMode", task.MathMode, ...
                convertArgs{:} );
            fprintf( 1, "** Converted Markdown doc to HTML\n" )

            % Execute MATLAB code and insert output into the HTML.
            docrun( html, ...
                "Level", task.Level, ...
                "Theme", task.FigureTheme, ...
                "FigureSize", task.FigureSize )
            fprintf( 1, "** Inserted MATLAB output into doc\n" )

            % Build the documentation search index.
            docindex( root )
            fprintf( 1, "** Indexed doc\n" )

        end % buildDoc

    end % methods ( TaskAction )

end % classdef

function root = resolveRoot( md, configuredRoot )
%resolveRoot  Resolve the publishing root using docconvert's rules.

arguments ( Input )
    md(:, 1) struct
    configuredRoot(1, :) string {mustBeFolder, mustBeScalarOrEmpty}
end

arguments ( Output )
    root(1, :) string {mustBeScalarOrEmpty}
end

folders = reshape( {md.folder}, size( md ) );
if ~isempty( configuredRoot )
    rootInfo = dir( configuredRoot );
    root = string( rootInfo(1).folder );
    assert( isequal( docmaker.superfolder( root, folders{:} ), root ), ...
        "docmaker:InvalidValue", ...
        "Markdown documents must be under folder %s.", root )
else
    root = string( docmaker.superfolder( folders{:} ) );
end % if

end % resolveRoot
