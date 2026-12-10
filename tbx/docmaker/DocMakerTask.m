classdef DocMakerTask < matlab.buildtool.Task
    %DocMakerTask  Generate toolbox documentation using DocMaker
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
        % Markdown converter.
        Converter(1, 1) string {mustBeMember( ...
            Converter, ["cmark", "github", "gitlab"] )} = "cmark"
        % Batching level.
        Level(1, 1) double {mustBeInteger, ...
            mustBeInRange( Level, 0, 7 )} = 0
        % Figure theme.
        FigureTheme {docmaker.mustBeTheme( FigureTheme )} = "none"
        % Figure size.
        FigureSize(1, 2) double {mustBePositive, mustBeReal} = ...
            docmaker.getDefaultFigureSize()
    end % properties

    properties ( Dependent, Hidden )
        Interpreter(1, 1) string {mustBeMember( ...
            Interpreter, ["none", "latex"] )} % legacy
    end % properties ( Dependent, Hidden )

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

            % Derive the task outputs.

            % HTML files.
            md = docmaker.dir( markdownFiles{:} );
            [~, name] = fileparts( string( {md.name} ) );
            mdFolders = string( {md.folder} );
            html = fullfile( mdFolders, name + ".html" );
            task.HTMLFiles = html;

            % Root folder.
            if ~isempty( task.Root )
                rootInfo = dir( task.Root );
                root = rootInfo(1).folder;
            else
                root = docmaker.superfolder( md.folder );
            end % if

            % XML files.
            task.XMLFiles = fullfile( root, ["info.xml", "helptoc.xml"] );

            % Resources folder.
            task.Resources = fullfile( root, "resources" );

            % Search index.
            task.SearchIndex = fullfile( root, "helpsearch-v*" );

            % Add the task metadata.
            task.Description = ...
                "Generate toolbox documentation using DocMaker";

            % Assign any user-specified properties.
            props = string( fieldnames( namedArgs ).' );
            for prop = props
                task.(prop) = namedArgs.(prop);
            end % for

        end % constructor

        function interpreter = get.Interpreter( task )
            %get.Interpreter  Map MathMode to (legacy) Interpreter

            switch task.MathMode
                case {"off", "plain"}
                    interpreter = "none";
                case "typeset"
                    interpreter = "latex";
            end

        end % get.Interpreter

        function task = set.Interpreter( task, interpreter )
            %set.Interpreter  Map (legacy) Interpreter to MathMode

            switch interpreter
                case "none"
                    task.MathMode = "off";
                case "latex"
                    task.MathMode = "typeset";
            end

        end % set.Interpreter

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
            convertArgs = {};
            if ~isempty( task.Stylesheets )
                convertArgs = {"Stylesheets", task.Stylesheets};
            end % if

            if ~isempty( task.Scripts )
                convertArgs = [convertArgs, {"Scripts", task.Scripts}];
            end % if

            if ~isempty( task.Root )
                convertArgs = [convertArgs, {"Root", task.Root}];
            end % if

            % Convert Markdown to HTML.
            html = docconvert( task.MarkdownFiles.paths(), ...
                "Theme", task.Theme, ...
                "MathMode", task.MathMode, ...
                "Converter", task.Converter, ...
                convertArgs{:} );
            fprintf( 1, "** Converted Markdown doc to HTML\n" )

            % Execute MATLAB code and insert output into the HTML.
            docrun( html, ...
                "Level", task.Level, ...
                "Theme", task.FigureTheme, ...
                "FigureSize", task.FigureSize )
            fprintf( 1, "** Inserted MATLAB output into doc\n" )

            % Build the documentation search index.
            if ~isempty( task.Root )
                pRoot = task.Root;
            else
                sMd = docmaker.dir( task.MarkdownFiles.paths() );
                pMd = reshape( {sMd.folder}, size( sMd ) );
                pRoot = docmaker.superfolder( pMd{:} );
            end % if
            docindex( pRoot, "Converter", task.Converter )
            fprintf( 1, "** Indexed doc\n" )

        end % buildDoc

    end % methods ( TaskAction )

end % classdef
