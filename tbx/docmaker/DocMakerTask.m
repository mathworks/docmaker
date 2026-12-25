classdef DocMakerTask < matlab.buildtool.Task
    %DocMakerTask  Custom build task for generating documentation
    %
    %   t = DocMakerTask(md) creates a build task for the Markdown
    %   documents md. Specify absolute or relative paths as strings,
    %   character vectors, a cell array of character vectors, or a
    %   FileCollection. Paths may include wildcards.
    %
    %   Multiple documents can also be specified as
    %   DocMakerTask(md1,md2,...). DocMakerTask() starts with no documents.
    %
    %   t = DocMakerTask(...,"Root",r) publishes shared resources and
    %   indexes under r. By default, the root is the lowest common
    %   ancestor of the Markdown files. HTML is generated beside each
    %   source file.
    %
    %   t = DocMakerTask(...,"Theme",theme) sets the documentation theme.
    %   Other options include MathMode, Stylesheets, Scripts, Level,
    %   FigureTheme, and FigureSize.
    %
    %   See also: docconvert, docrun, docindex

    %   Copyright 2026 The MathWorks, Inc.

    properties ( SetAccess = private, TaskInput )
        % Documentation files in Markdown format
        MarkdownFiles (1,:) matlab.buildtool.io.FileCollection = ...
            matlab.buildtool.io.FileCollection.empty( 1, 0 )
    end

    properties ( Dependent, TaskInput )
        % Documentation root, must be an ancestor of the Markdown files
        Root (1,1) string {mustBeFolder}
    end

    properties ( Dependent, AbortSet )
        % Root selection mode, "auto" or "manual"
        RootMode (1,1) string {mustBeMember( RootMode, ["auto", "manual"] )}
    end

    properties ( Access = private )
        % Backing for Root
        Root_ (1,1) string = ""
        % Backing for RootMode
        RootMode_ (1,1) string = "auto"
    end

    properties ( TaskInput )
        % Documentation theme, "light", "dark", or "auto"
        Theme (1,1) string {mustBeMember( ...
            Theme, ["light", "dark", "auto"] )} = "auto"
        % Math handling mode, "off", "plain", or "typeset"
        MathMode (1,1) string {mustBeMember( ...
            MathMode, ["off", "plain", "typeset"] )} = "off"
        % Stylesheets to include
        Stylesheets (1,:) matlab.buildtool.io.FileCollection = ...
            matlab.buildtool.io.FileCollection.empty( 1, 0 )
        % Scripts to include
        Scripts (1,:) matlab.buildtool.io.FileCollection = ...
            matlab.buildtool.io.FileCollection.empty( 1, 0 )
        % Batching level, from 0 to 7
        Level (1,1) double {mustBeInteger, ...
            mustBeInRange( Level, 0, 7 )} = 0 %#ok<MUSTINRANGE>
        % Figure theme, "none", "light", "dark", "auto", or a scalar GraphicsTheme
        FigureTheme {docmaker.mustBeTheme( FigureTheme )} = "none"
        % Figure size
        FigureSize (1,2) double {mustBePositive, mustBeReal, mustBeFinite} = ...
            docmaker.getDefaultFigureSize()
    end

    properties ( Dependent, SetAccess = private, Hidden, TaskInput )
        % Markdown table of contents file
        TocFile (1,:) matlab.buildtool.io.FileCollection
    end

    properties ( Dependent, SetAccess = private, TaskOutput )
        % Documentation files in HTML format
        HTMLFiles (1,:) matlab.buildtool.io.FileCollection
        % Documentation resources folder
        Resources (1,:) matlab.buildtool.io.FileCollection
        % Index files (info.xml and helptoc.xml)
        XMLFiles (1,:) matlab.buildtool.io.FileCollection
        % Documentation search index
        SearchIndex (1,:) matlab.buildtool.io.FileCollection
    end

    methods

        function obj = DocMakerTask( md, options )
            %DocMakerTask  Create a documentation build task
            %
            %   t = DocMakerTask(md)
            %   t = DocMakerTask(md1,md2,...)
            %   t = DocMakerTask(...,o1,v1,o2,v2,...)

            arguments ( Repeating )
                md
            end

            arguments
                options.?DocMakerTask % options from properties
            end

            % Collect Markdown files
            for k = 1:numel( md )
                if ~isa( md{k}, "matlab.buildtool.io.FileCollection" )
                    mustBeText( md{k} )
                    md{k} = matlab.buildtool.io.FileCollection.fromPaths( md{k} );
                end
                md{k} = reshape( md{k}, 1, [] );
            end
            if ~isempty( md )
                obj.MarkdownFiles = [md{:}];
            end
            docmaker.dir( obj.MarkdownFiles.absolutePaths() );

            % Set defaults
            obj.Description = "Generate toolbox documentation " + ...
                "using MATLAB DocMaker";

            % Apply options
            o = fieldnames( options );
            for ii = 1:numel( o )
                switch o{ii}
                    case "RootMode"
                        % ignore
                    otherwise
                        obj.( o{ii} ) = options.( o{ii} );
                end
            end

        end % constructor

    end % methods

    methods

        function root = get.Root( obj )

            switch obj.RootMode_
                case "auto" % inferred
                    files = obj.MarkdownFiles.absolutePaths();
                    if isempty( files )
                        root = ""; % placeholder
                    else
                        root = docmaker.superfolder( fileparts( files ) );
                    end
                case "manual" % specified
                    root = obj.Root_;
            end

        end % get.Root

        function obj = set.Root( obj, root )

            % Resolve the absolute root
            [~, a] = fileattrib( root ); %#ok<FILEATTRIB>
            root = string( a.Name );

            % Check
            folders = fileparts( obj.MarkdownFiles.absolutePaths() );
            if docmaker.superfolder( root, folders ) ~= root
                throwAsCaller( MException( "docmaker:InvalidValue", ...
                    "Markdown documents must be under folder %s.", root ) )
            end

            % Set
            obj.Root_ = root;
            obj.RootMode_ = "manual";

        end % set.Root

        function mode = get.RootMode( obj )

            mode = obj.RootMode_;

        end % get.RootMode

        function obj = set.RootMode( obj, mode )

            % Check
            switch mode
                case "auto"
                    root = ""; % clear the specified Root
                case "manual"
                    root = obj.Root; % lock in the current Root
                    if root == ""
                        throwAsCaller( MException( "docmaker:InvalidValue", ...
                            "Cannot set RootMode to ""%s"" when Root is empty.", mode ) )
                    end
            end

            % Set
            obj.Root_ = root;
            obj.RootMode_ = mode;

        end % set.RootMode

        function files = get.HTMLFiles( obj )

            % Find Markdown files
            md = obj.MarkdownFiles.absolutePaths();
            [p, n, e] = fileparts( md );
            tf = isfile( md ) & lower( e ) == ".md";

            % Return corresponding HTML files
            html = fullfile( p(tf), n(tf) + ".html" );
            html = unique( html, "stable" );
            files = matlab.buildtool.io.FileCollection.fromPaths( html );

        end % get.HTMLFiles

        function files = get.Resources( obj )

            root = obj.Root;
            if root == ""
                files = matlab.buildtool.io.FileCollection.empty( 1, 0 );
            else
                files = matlab.buildtool.io.FileCollection.fromPaths( ...
                    fullfile( root, "resources" ) );
            end

        end % get.Resources

        function files = get.XMLFiles( obj )

            root = obj.Root;
            if root == ""
                files = matlab.buildtool.io.FileCollection.empty( 1, 0 );
            else
                files = matlab.buildtool.io.FileCollection.fromPaths( ...
                    fullfile( root, ["info.xml", "helptoc.xml"] ) );
            end

        end % get.XMLFiles

        function files = get.SearchIndex( obj )

            root = obj.Root;
            if root == ""
                files = matlab.buildtool.io.FileCollection.empty( 1, 0 );
            else
                files = matlab.buildtool.io.FileCollection.fromPaths( ...
                    fullfile( root, "helpsearch-v*" ) );
            end

        end % get.SearchIndex

        function files = get.TocFile( obj )

            root = obj.Root;
            if root == ""
                files = matlab.buildtool.io.FileCollection.empty( 1, 0 );
            else
                files = matlab.buildtool.io.FileCollection.fromPaths( ...
                    fullfile( root, "helptoc.md" ) );
            end

        end % get.TocFile

    end % methods

    methods ( TaskAction )

        function buildDoc( obj, ~ )
            %buildDoc  Build the toolbox documentation
            %
            %   buildDoc(t,c) generates the toolbox documentation by
            %   running docconvert, docrun and docindex in turn.

            % Prepare safe Root arguments
            root = obj.Root;
            if root == ""
                rootArgs = cell( 1, 0 );
            else
                rootArgs = {"Root", root};
            end

            % Convert Markdown files to HTML
            fHtml = docconvert( obj.MarkdownFiles.absolutePaths(), ...
                rootArgs{:}, ...
                "Theme", obj.Theme, ...
                "MathMode", obj.MathMode, ...
                "Stylesheets", obj.Stylesheets.absolutePaths(), ...
                "Scripts", obj.Scripts.absolutePaths() );
            fprintf( 1, "[%c] Converted Markdown files to HTML\n", 0x2713 )

            % Execute MATLAB code and insert output into the HTML
            docrun( fHtml, ...
                "Level", obj.Level, ...
                "Theme", obj.FigureTheme, ...
                "FigureSize", obj.FigureSize )
            fprintf( 1, "[%c] Inserted MATLAB output into HTML files\n", 0x2713 )

            % Build the documentation search index
            if root ~= ""
                docindex( root )
                fprintf( 1, "[%c] Indexed HTML files\n", 0x2713 )
            end

        end % buildDoc

    end % actions

end % classdef
