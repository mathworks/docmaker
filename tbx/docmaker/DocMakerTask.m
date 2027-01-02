classdef DocMakerTask < matlab.buildtool.Task
    %DocMakerTask  Custom build task for generating documentation
    %
    %   t = DocMakerTask(md) creates a build task for the Markdown
    %   documents md. Wildcards and relative paths are permitted.
    %   Files must have the extension .md.
    %
    %   Multiple documents can also be specified as
    %   t = DocMakerTask(md1,md2,...). DocMakerTask() starts with no documents.
    %
    %   t = DocMakerTask(...,"Root",r) sets the root folder for shared
    %   resources. It must be a common ancestor of the Markdown source
    %   folders.
    %
    %   t = DocMakerTask(...,"Theme",theme) sets the documentation theme.
    %
    %   t = DocMakerTask(...,"MathMode",m) sets how Markdown math is handled.
    %
    %   t = DocMakerTask(...,"Syntax",sh) controls syntax highlighting.
    %
    %   t = DocMakerTask(...,"Stylesheets",css) includes the stylesheet(s) css.
    %   Files must have the extension .css.
    %
    %   t = DocMakerTask(...,"Scripts",js) includes the script(s) js.
    %   Files must have the extension .js.
    %
    %   See docconvert for more details on Root, Theme, MathMode, Syntax,
    %   Stylesheets, and Scripts.
    %
    %   t = DocMakerTask(...,"Level",n) sets the batching level n.
    %
    %   t = DocMakerTask(...,"FigureSize",s) sets the default figure size s.
    %
    %   t = DocMakerTask(...,"FigureTheme",f) passes f as the Theme option
    %   to docrun.
    %
    %   See docrun for more details on Level, FigureSize, and Theme.
    %
    %   t = DocMakerTask(...,"Description",d) sets the task description.
    %
    %   You can also set these options as properties after construction.
    %   See matlab.buildtool.Task for other inherited properties.
    %
    %   Set RootMode after construction to control root selection.
    %   With "auto" (default), Root is the lowest common ancestor of the
    %   Markdown source folders. Setting Root switches RootMode to
    %   "manual". You can also set RootMode to "manual" to keep the current
    %   root, or set it to "auto" to restore automatic selection.
    %
    %   Read-only properties
    %
    %   These properties are FileCollection objects for the task's
    %   Markdown input and expected build outputs.
    %
    %   MarkdownFiles - Markdown source files
    %   HTMLFiles     - HTML files written beside the Markdown sources
    %   Resources     - Shared resources folder resources in Root
    %   XMLFiles      - Index files info.xml and helptoc.xml in Root
    %   SearchIndex   - Search database folder Root/helpsearch-v*
    %
    %   For incremental builds, the hidden TocFile property tracks the
    %   table of contents file helptoc.md in Root.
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
        % Syntax highlighting, "on" or "off"
        Syntax (1,1) matlab.lang.OnOffSwitchState = "on"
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
                md (1,:) string
            end

            arguments
                options.?DocMakerTask % options from properties
            end

            % Combine inputs
            md = [strings(1,0), md{:}];

            % Check inputs
            tMd = docmaker.dir( md );
            obj.checkMarkdown( tMd.file, tMd.extension, tMd.ok );

            % Check for a common ancestor
            if height( tMd ) > 0 && docmaker.superfolder( tMd.folder ) == ""
                throwAsCaller( MException( "docmaker:InvalidValue", ...
                    "Markdown document(s) must be under a common folder." ) )
            end

            % Assign MarkdownFiles
            obj.MarkdownFiles = matlab.buildtool.io.FileCollection.fromPaths( md );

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
            root = docmaker.abspath( root );

            % Check
            folders = fileparts( obj.MarkdownFiles.absolutePaths() );
            if docmaker.superfolder( root, folders ) ~= root
                throwAsCaller( MException( "docmaker:InvalidValue", ...
                    "Markdown document(s) must be under folder %s.", root ) )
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
            [md, ok] = docmaker.abspath( md(:) );
            [p, n, e] = fileparts( md );
            obj.checkMarkdown( md, e, ok );

            % Return corresponding HTML files
            html = fullfile( p, n + ".html" );
            html = unique( html, "stable" );
            files = matlab.buildtool.io.FileCollection.fromPaths( html );

        end % get.HTMLFiles

        function files = get.Resources( obj )

            root = obj.Root;
            if root == ""
                files = matlab.buildtool.io.FileCollection.empty( 1, 0 );
            else
                pRez = fullfile( root, "resources" );
                files = matlab.buildtool.io.FileCollection.fromPaths( pRez );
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

    methods ( Access = private, Static )

        function checkMarkdown( md, extension, ok )
            % Validate the complete collection before declaring outputs.
            if any( ~ok )
                warning( "docmaker:UnverifiedPath", ...
                    "Cannot verify stored path(s):\n    %s", ...
                    strjoin( md(~ok), newline + "    " ) )
            end
            valid = extension == ".md" & isfile( md );
            if any( ~valid )
                throwAsCaller( MException( "docmaker:InvalidValue", ...
                    "Markdown document(s) must have extension .md:\n    %s", ...
                    strjoin( md(~valid), newline + "    " ) ) )
            end
        end % checkMarkdown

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
                "Syntax", obj.Syntax, ...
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
