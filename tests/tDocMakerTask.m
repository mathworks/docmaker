classdef tDocMakerTask < matlab.unittest.TestCase
    %tDocMakerTask Tests for DocMakerTask.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    properties ( Access = private )
        % Custom build task.
        Task {mustBeScalarOrEmpty} % matlab.buildtool.Task, but this fails before R2022b
        % Tests folder.
        TestsFolder(:, 1) string {mustBeFolder, mustBeScalarOrEmpty}
        % Test file name.
        TestFile(1, 1) string = "Example.md"
    end % properties ( Access = private )

    properties ( TestParameter )
        RootStyle = {"absolute", "relative"}
    end % properties ( TestParameter )

    methods ( TestClassSetup )

        function filterVersion( testCase )

            testCase.assumeTrue( ~isMATLABReleaseOlderThan( "R2025a" ), ...
                "This test is for R2025a or later." )

        end % filterVersion

        function setTestsFolder( testCase )

            testCase.TestsFolder = fileparts( mfilename( "fullpath" ) );

        end % setTestsFolder

    end % methods ( TestClassSetup )

    methods ( TestMethodSetup )

        function setupTask( testCase )

            % Use fixed figure settings for the shared example
            md = fullfile( testCase.TestsFolder, testCase.TestFile );
            testCase.Task = DocMakerTask( md, ...
                "Theme", "light", ...
                "FigureTheme", "light", ...
                "FigureSize", [600, 400] );

        end % setupTask

    end % methods ( TestMethodSetup )

    methods ( Test )

        function tTaskArgumentsAreSetCorrectly( testCase )

            % Derive the expected paths from the example file name
            md = fullfile( testCase.TestsFolder, testCase.TestFile );
            [~, name] = fileparts( testCase.TestFile );
            html = fullfile( testCase.TestsFolder, name + ".html" );
            xml = fullfile( testCase.TestsFolder, ...
                ["info.xml", "helptoc.xml"] );
            res = fullfile( testCase.TestsFolder, "resources" );
            ind = fullfile( testCase.TestsFolder, "helpsearch-v*" );

            % Compare the task declarations as buildtool file collections
            fc = @matlab.buildtool.io.FileCollection.fromPaths;
            testCase.verifyEqual( testCase.Task.MarkdownFiles, ...
                fc( md ), ...
                "The task input files were not set correctly." )
            testCase.verifyEqual( testCase.Task.HTMLFiles, ...
                fc( html ), ...
                "The task output HTML files were not set correctly." )
            testCase.verifyEqual( testCase.Task.XMLFiles, ...
                fc( xml ), ...
                "The task output XML files were not set correctly." )
            testCase.verifyEqual( testCase.Task.Resources, ...
                fc( res ), ...
                "The task output resources folder was not set correctly." )
            testCase.verifyEqual( testCase.Task.SearchIndex, ...
                fc( ind ), ...
                "The task output search index folder was not set " + ...
                "correctly." )

        end % tTaskArgumentsAreSetCorrectly

        function tTaskAcceptsMathMode( testCase )

            md = fullfile( testCase.TestsFolder, testCase.TestFile );
            task = DocMakerTask( md, "MathMode", "plain" );

            testCase.verifyEqual( task.MathMode, "plain" )

        end % tTaskAcceptsMathMode

        function tTaskMathModeConvertsTypesetMath( testCase )

            % Work on a temporary copy of the LaTeX fixture
            sourceFolder = testCase.TestsFolder;
            taskFolder = tempname;
            mkdir( taskFolder )
            testCase.addTeardown( @() rmdir( taskFolder, "s" ) )
            copyfile( fullfile( sourceFolder, "LaTeXExample.md" ), taskFolder )

            markdownFile = fullfile( taskFolder, "LaTeXExample.md" );
            task = DocMakerTask( markdownFile, ...
                "Root", taskFolder, "MathMode", "typeset" );

            % Pass the task settings to the Markdown converter
            output = docconvert( task.MarkdownFiles.paths(), ...
                "Root", task.Root, "MathMode", task.MathMode );

            % Check for display math and the KaTeX script
            html = fileread( output );
            testCase.verifyTrue( contains( html, "resources/katex.min.js" ) )
            testCase.verifyTrue( contains( html, ...
                'data-math-style="display"' ) )
            testCase.verifyEqual( task.MathMode, "typeset" )

        end % tTaskMathModeConvertsTypesetMath

        function tNestedRootMatchesGeneratedOutputs( testCase, RootStyle )

            [root, md] = createNestedDocs( testCase );
            configuredRoot = root;
            if RootStyle == "relative"
                % Resolve the relative root from its parent directory
                testCase.applyFixture( ...
                    matlab.unittest.fixtures.CurrentFolderFixture( ...
                    fileparts( root ) ) );
                configuredRoot = "docs";
            end % if
            task = DocMakerTask( md, "Root", configuredRoot );
            testCase.verifyEqual( task.RootMode, "manual" )

            % Compare the task outputs with the nested page and its URLs
            verifyOutputs( testCase, task, root, md )
            verifyConvertedOutputs( testCase, task )
            html = fileread( task.HTMLFiles.paths() );
            testCase.verifyTrue( contains( html, "Nested guide" ) )
            testCase.verifyTrue( contains( html, "../resources/" ), ...
                "Nested HTML must reference resources at the root." )

        end % tNestedRootMatchesGeneratedOutputs

        function tPublishesFootnotesWithExecutionAndSearchIndex( testCase )
            [root, md] = createNestedDocs( testCase );
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( root ) );
            testCase.applyFixture( matlab.unittest.fixtures.CurrentFolderFixture( ...
                fileparts( root ) ) );
            writeText( md, join( [ ...
                "# Nested guide"
                ""
                "The calculation is exact.[^note]"
                ""
                "```matlab"
                "disp(6 * 7)"
                "```"
                ""
                "[^note]: See the [guide](guide.md)." ], newline() ) );
            plan = buildplan;
            plan("doc") = DocMakerTask( md, "Root", root );

            result = run( plan, "doc" );

            testCase.assertFalse( result.Failed )
            task = plan("doc");
            verifyGeneratedOutputs( testCase, task )
            html = fileread( task.HTMLFiles.paths() );
            testCase.verifySubstring( html, 'href="#fn-1"' )
            testCase.verifySubstring( html, 'id="fn-1"' )
            testCase.verifySubstring( html, 'href="#fnref-1"' )
            testCase.verifySubstring( html, 'id="fnref-1"' )
            testCase.verifySubstring( html, 'href="guide.html"' )
            testCase.verifySubstring( html, 'class="docmaker-output"' )
            testCase.verifySubstring( html, "42" )
        end

        function tCaseAliasesRetainSpellingInDeclaredOutputs( testCase )
            [root, md] = createNestedDocs( testCase );

            % Require a filesystem that resolves the alternate spelling
            alias = fullfile( root, "NESTED", "GUIDE.MD" );
            testCase.assumeTrue( isfile( alias ), ...
                "The test directory must accept alternate case." )
            folder = fileparts( md );
            pattern = fullfile( folder, "*.md" );
            rootAlias = fullfile( fileparts( root ), "DOCS" );

            % Exercise the aliases with inferred and explicit roots
            auto = DocMakerTask( alias, pattern );
            task = DocMakerTask( alias, pattern, "Root", rootAlias );
            [html, resources] = docconvert( task.MarkdownFiles.absolutePaths(), ...
                "Root", rootAlias );

            % The declaration uses the input spelling, and conversion uses stored case.
            storedHtml = fullfile( folder, "guide.html" );
            declaredHtml = [fullfile( root, "NESTED", "GUIDE.html" ), storedHtml];
            testCase.verifyEqual( auto.Root, folder )
            testCase.verifyEqual( auto.HTMLFiles.paths(), ...
                declaredHtml )
            testCase.verifyEqual( task.Root, root )
            testCase.verifyEqual( task.HTMLFiles.paths(), auto.HTMLFiles.paths() )
            testCase.verifyEqual( html, storedHtml )
            testCase.verifyEqual( resources, task.Resources.paths() )
            testCase.verifyTrue( isfile( html ) )
        end % tCaseAliasesRetainSpellingInDeclaredOutputs

        function tDefaultRootUsesNestedSourceFolder( testCase )

            [~, md] = createNestedDocs( testCase );
            root = fileparts( md );

            % Put the table of contents alongside the single nested source
            writeText( fullfile( root, "helptoc.md" ), ...
                "# Nested documentation" + newline + newline + ...
                "* [Guide](guide.md)" + newline );
            task = DocMakerTask( md );

            verifyOutputs( testCase, task, root, md )
            verifyConvertedOutputs( testCase, task )

        end % tDefaultRootUsesNestedSourceFolder

        function tDefaultRootUsesCommonAncestor( testCase )

            [root, md] = createNestedDocs( testCase );

            % Add a source in a sibling folder under the shared root
            sibling = fullfile( root, "sibling" );
            mkdir( sibling )
            otherMD = fullfile( sibling, "other.md" );
            writeText( otherMD, "# Other guide" + newline );
            task = DocMakerTask( md, otherMD );

            verifyOutputs( testCase, task, root, [md, otherMD] )
            verifyConvertedOutputs( testCase, task )

        end % tDefaultRootUsesCommonAncestor

        function tUnrelatedRootIsRejected( testCase )

            [root, md] = createNestedDocs( testCase );

            % Choose a sibling root that excludes the Markdown source
            unrelated = fullfile( fileparts( root ), "unrelated" );
            mkdir( unrelated )

            testCase.verifyError( ...
                @() DocMakerTask( md, "Root", unrelated ), ...
                "docmaker:InvalidValue", ...
                "An explicit root must contain every source document." )

            % Check that the rejected root leaves no generated files
            testCase.verifyFalse( isfile( replace( md, ".md", ...
                ".html" ) ) )
            testCase.verifyFalse( isfolder( fullfile( root, ...
                "resources" ) ) )
            testCase.verifyFalse( isfolder( fullfile( unrelated, ...
                "resources" ) ) )

        end % tUnrelatedRootIsRejected

        function tRootModeUpdatesOutputsInPlan( testCase )

            [root, md] = createNestedDocs( testCase );

            % Start with the source folder as the inferred root
            plan = buildplan;
            plan("doc") = DocMakerTask( md );
            testCase.verifyEqual( plan("doc").RootMode, "auto" )
            verifyOutputs( testCase, plan("doc"), fileparts( md ), md )

            % Use the explicit parent root and check the new output paths
            plan("doc").Root = root;
            testCase.verifyEqual( plan("doc").RootMode, "manual" )
            verifyOutputs( testCase, plan("doc"), root, md )

            % Return to the inferred root and its original outputs
            plan("doc").RootMode = "auto";
            verifyOutputs( testCase, plan("doc"), fileparts( md ), md )

        end % tRootModeUpdatesOutputsInPlan

        function tManualModeRequiresRoot( testCase )

            [~, md] = createNestedDocs( testCase );

            % An unmatched pattern gives the task no root to retain
            pattern = fullfile( fileparts( md ), "missing*.md" );
            task = DocMakerTask( pattern );
            testCase.verifyError( ...
                @() setfield( task, 'RootMode', "manual" ), ...
                "docmaker:InvalidValue" )

            % A matched source gives manual mode a root to retain
            task = DocMakerTask( md );
            task.RootMode = "manual";
            testCase.verifyEqual( task.RootMode, "manual" )
            testCase.verifyEqual( task.Root, fileparts( md ) )

        end % tManualModeRequiresRoot

        function tConstructorIgnoresRootMode( testCase )

            [root, md] = createNestedDocs( testCase );

            % Without an explicit root the constructor selects auto mode
            task = testCase.assertWarningFree( ...
                @() DocMakerTask( md, "RootMode", "manual" ) );
            testCase.verifyEqual( task.RootMode, "auto" )
            testCase.verifyEqual( task.Root, fileparts( md ) )

            % Providing a root selects manual mode
            task = testCase.assertWarningFree( ...
                @() DocMakerTask( md, "Root", root, "RootMode", "auto" ) );
            testCase.verifyEqual( task.RootMode, "manual" )
            testCase.verifyEqual( task.Root, root )

            % The constructor still validates values supplied for RootMode
            testCase.verifyError( ...
                @() DocMakerTask( md, "RootMode", "invalid" ), ...
                "MATLAB:validators:mustBeMember" )

        end % tConstructorIgnoresRootMode

        function tWildcardOutputsFollowNewSources( testCase )

            [root, md] = createNestedDocs( testCase );

            % Start with an unmatched wildcard and no inferred root
            folder = fullfile( fileparts( md ), "examples.md" );
            mkdir( folder )
            pattern = fullfile( folder, "*.md" );
            task = DocMakerTask( pattern );
            testCase.verifyEqual( task.Root, "" )
            testCase.verifyEmpty( task.HTMLFiles )
            testCase.verifyEmpty( task.XMLFiles )
            testCase.verifyEmpty( task.Resources )
            testCase.verifyEmpty( task.SearchIndex )
            testCase.verifyEmpty( task.TocFile )
            testCase.verifyWarningFree( @() task.buildDoc() )

            % An explicit root gives the empty task index outputs
            task.Root = root;
            testCase.verifyEmpty( task.HTMLFiles )
            testCase.verifyEqual( task.XMLFiles.paths(), fullfile( root, ...
                ["info.xml", "helptoc.xml"] ) )
            testCase.verifyEqual( task.Resources.paths(), ...
                fullfile( root, "resources" ) )
            testCase.verifyEqual( task.SearchIndex.Pattern, ...
                fullfile( root, "helpsearch-v*" ) )
            testCase.verifyEqual( task.TocFile.paths(), ...
                fullfile( root, "helptoc.md" ) )
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( root ) );
            testCase.verifyWarningFree( @() task.buildDoc() )
            testCase.verifyTrue( all( isfile( task.XMLFiles.paths() ) ) )
            testCase.verifyNotEmpty( task.SearchIndex.paths() )

            % Add a matching file and check that the task picks it up
            extra = fullfile( folder, "extra.v1.md" );
            writeText( extra, "# Extra guide" + newline );
            verifyOutputs( testCase, task, root, extra )
            testCase.verifyFalse( isfile( task.HTMLFiles.paths() ) )

            % The explicit file and matching glob each declare the output
            overlapping = DocMakerTask( extra, pattern, "Root", root );
            html = task.HTMLFiles.paths();
            testCase.verifyEqual( overlapping.HTMLFiles.paths(), ...
                [html, html] )

        end % tWildcardOutputsFollowNewSources

        function tHtmlOutputsMatchStoredMarkdownBasename( testCase )
            [root, md] = createNestedDocs( testCase );

            extra = fullfile( fileparts( md ), "Notes.v1.md" );
            writeText( extra, "# Notes" + newline );

            task = DocMakerTask( [md, extra], "Root", root );

            verifyOutputs( testCase, task, root, [md, extra] )
            verifyConvertedOutputs( testCase, task )
        end % tHtmlOutputsMatchStoredMarkdownBasename

        function tRejectsStoredMixedCaseMarkdown( testCase )
            [root, md] = createNestedDocs( testCase );
            pattern = fullfile( fileparts( md ), "Notes.*" );
            task = DocMakerTask( md, pattern, "Root", root );
            extra = fullfile( fileparts( md ), "Notes.MD" );
            writeText( extra, "# Notes" + newline );

            html = fullfile( fileparts( md ), ["guide.html", "Notes.html"] );
            testCase.verifyError( @() DocMakerTask( extra ), "docmaker:InvalidValue" )
            testCase.verifyEqual( task.HTMLFiles.paths(), html )
            testCase.verifyError( @() task.buildDoc(), "docmaker:InvalidValue" )
            testCase.verifyFalse( any( isfile( html ) ) )
        end % tRejectsStoredMixedCaseMarkdown

        function tWarnsOnUnverifiableMarkdownAndAcceptsTask( testCase )
            testCase.assumeTrue( isunix(), "The test uses POSIX folder permissions." )
            [root, md] = createNestedDocs( testCase );
            rootArg = "'" + replace( root, "'", "'\''" ) + "'";
            testCase.addTeardown( @() testCase.verifyEqual( ...
                system( "chmod u+r " + rootArg ), 0 ) );
            testCase.assertEqual( system( "chmod a-r " + rootArg ), 0 )
            testCase.assumeNotEqual( system( "ls " + rootArg + " 2>/dev/null" ), ...
                0, "The test requires an unlistable parent." )

            task = testCase.verifyWarning( @() DocMakerTask( md ), ...
                "docmaker:UnverifiedPath" );
            files = testCase.verifyWarningFree( @() task.HTMLFiles );

            testCase.verifyEqual( task.MarkdownFiles.absolutePaths(), md )
            testCase.verifyEqual( files.absolutePaths(), ...
                fullfile( fileparts( md ), "guide.html" ) )
        end % tWarnsOnUnverifiableMarkdownAndAcceptsTask

        function tConfiguredInputsAndMetadataArePreserved( testCase )

            [root, md] = createNestedDocs( testCase );
            task = DocMakerTask( md, ...
                "Root", root, "Description", "Custom documentation" );

            verifyOutputs( testCase, task, root, md )
            testCase.verifyEqual( task.Description, ...
                "Custom documentation" )

        end % tConfiguredInputsAndMetadataArePreserved

        function tIncrementalBuildAndCleanUseDeclaredOutputs( testCase )

            % Disable CI reporting plugins for nested builds
            pluginsVariable = ...
                "MW_MATLAB_BUILDTOOL_DEFAULT_PLUGINS_FCN_OVERRIDE";
            pluginsOverride = getenv( pluginsVariable );
            restorePlugins = onCleanup( ...
                @() setenv( pluginsVariable, pluginsOverride ) );
            setenv( pluginsVariable, "" )

            % Give the nested guide a MATLAB example that produces output
            [root, md] = createNestedDocs( testCase );
            fence = ["```matlab", "disp(91725)", "```", ""];
            writeText( md, join( ["# Nested guide", "", fence], newline ) );
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( root ) );

            % Stub the search indexer for incremental build checks
            stub = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture() );
            writelines( ["function builddocsearchdb( root )"; ...
                "    mkdir( root, ""helpsearch-v4_test"" )"; "end"], ...
                fullfile( stub.Folder, "builddocsearchdb.m" ) )
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( stub.Folder ) );

            % Write a build plan with a custom stylesheet and script
            style = fullfile( root, "custom.css" );
            script = fullfile( root, "custom.js" );
            writeText( style, "p { color: red; }" + newline );
            writeText( script, "window.docmakerTest = 1;" + newline );
            buildFile = fullfile( fileparts( root ), "buildfile.m" );
            source = [ ...
                "function plan = buildfile()"
                "plan = buildplan;"
                "root = fullfile( plan.RootFolder, ""docs"" );"
                "md = fullfile( root, ""nested"", ""guide.md"" );"
                "plan(""doc"") = DocMakerTask( md, ""Root"", root, ..."
                "    ""Stylesheets"", fullfile( root, ""custom.css"" ), ..."
                "    ""Scripts"", fullfile( root, ""custom*.js"" ) );"
                "plan(""clean"") = matlab.buildtool.tasks.CleanTask;"
                "end" ];
            writeText( buildFile, join( source, newline ) + newline );

            % Check the highlighting link on the first default build
            plan = matlab.buildtool.Plan.load( buildFile );
            task = plan("doc");
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            verifyGeneratedOutputs( testCase, task )
            testCase.verifySubstring( fileread( task.HTMLFiles.paths() ), ...
                "resources/highlight-render.js" )
            testCase.verifyEqual( task.SearchIndex.paths(), ...
                fullfile( root, "helpsearch-v4_test" ) )

            % Reload the unchanged plan and verify that it skips the build
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyTrue( result.TaskResults.UpToDate, ...
                "An unchanged documentation task must be up to date." )

            % Edit the table of contents and check the regenerated info.xml
            toc = fullfile( root, "helptoc.md" );
            writeText( toc, "# Updated documentation" + newline + newline + ...
                "* [Guide](nested/guide.md)" + newline );
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            testCase.verifySubstring( fileread( fullfile( root, "info.xml" ) ), ...
                "Updated documentation" )

            % Check that a stylesheet edit updates the copied file
            writeText( style, "p { color: blue; }" + newline );
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            testCase.verifySubstring( fileread( fullfile( ...
                task.Resources.paths(), "custom.css" ) ), "color: blue" )

            % Check that a script edit updates the copied file
            writeText( script, "window.docmakerTest = 2;" + newline );
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            testCase.verifySubstring( fileread( fullfile( ...
                task.Resources.paths(), "custom.js" ) ), ...
                "window.docmakerTest = 2;" )

            % Change the theme and check the linked stylesheet
            plan = matlab.buildtool.Plan.load( buildFile );
            plan("doc").Theme = "dark";
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            testCase.verifySubstring( fileread( task.HTMLFiles.paths() ), ...
                "github-markdown.css" )

            % Disable highlighting with the same theme and source files
            plan = matlab.buildtool.Plan.load( buildFile );
            plan("doc").Theme = "dark";
            plan("doc").Syntax = "off";
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            html = fileread( task.HTMLFiles.paths() );
            highlightFiles = ["github.min.css", "github-dark.min.css", ...
                "highlight.min.js", "matlab.min.js", "highlight-render.js"];
            testCase.verifyFalse( contains( html, highlightFiles ), ...
                'Syntax="off" must omit all highlighting links.' )
            testCase.verifyNotEmpty( regexp( html, ...
                'docmaker-output"[^>]*><pre[^>]*>\s*91725\s*</pre>', 'once' ) )

            % Edit the heading and preserve the fence for the clean rebuild
            writeText( md, join( ["# Updated guide", "", fence], newline ) );
            plan = matlab.buildtool.Plan.load( buildFile );
            plan("doc").Theme = "dark";
            plan("doc").Syntax = "off";
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            html = fileread( task.HTMLFiles.paths() );
            testCase.verifyTrue( contains( html, "Updated guide" ) )

            % Clean declared outputs and verify the inputs are preserved
            testCase.verifyWarningFree( @() buildtool( "clean", ...
                "-buildFile", buildFile ) )
            testCase.verifyFalse( any( isfile( task.HTMLFiles.paths() ) ) )
            testCase.verifyFalse( any( isfile( task.XMLFiles.paths() ) ) )
            testCase.verifyFalse( isfolder( task.Resources.paths() ) )
            testCase.verifyEmpty( task.SearchIndex.paths() )
            testCase.verifyTrue( isfile( md ) )
            testCase.verifyTrue( isfile( toc ) )
            testCase.verifyTrue( isfile( style ) )
            testCase.verifyTrue( isfile( script ) )

            % Rebuild with the defaults and check that highlighting returns
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            verifyGeneratedOutputs( testCase, task )
            testCase.verifySubstring( fileread( task.HTMLFiles.paths() ), ...
                "../resources/highlight-render.js" )

        end % tIncrementalBuildAndCleanUseDeclaredOutputs

        function tExecutingTaskIsWarningFree( testCase )

            taskRunner = @() testCase.Task.buildDoc();
            tests = string( fileparts( mfilename( "fullpath" ) ) );
            html = fullfile( tests, "Example.html" );
            xml = fullfile( tests, "*.xml" );
            resources = fullfile( tests, "resources" );
            helpsearch = fullfile( tests, "helpsearch-v*" );

            % Register local cleanup for files generated beside Example.md
            ci = strcmp( getenv( "GITHUB_ACTIONS" ), "true" );
            if ~ci
                testCase.addTeardown( @() delete( html ) )
                testCase.addTeardown( @() delete( xml ) )
                testCase.addTeardown( @() rmdir( resources, ...
                    "Recursive", true ) )
                testCase.addTeardown( @() rmdir( helpsearch, ...
                    "Recursive", true ) )
            end % if

            testCase.verifyWarningFree( taskRunner, ...
                "Running the DocMakerTask was not warning-free." )

        end % tExecutingTaskIsWarningFree

    end % methods ( Test )

end % classdef

function [root, md] = createNestedDocs( testCase )
%createNestedDocs  Create isolated documentation with a nested page.

arguments ( Input )
    testCase(1, 1) matlab.unittest.TestCase
end

arguments ( Output )
    root(1, 1) string {mustBeFolder}
    md(1, 1) string {mustBeFile}
end

fixture = testCase.applyFixture( ...
    matlab.unittest.fixtures.TemporaryFolderFixture() );
root = fullfile( string( fixture.Folder ), "docs" );
mkdir( fullfile( root, "nested" ) )
md = fullfile( root, "nested", "guide.md" );
writeText( md, "# Nested guide" + newline );

% Link to the nested page from the root table of contents
writeText( fullfile( root, "helptoc.md" ), ...
    "# Documentation" + newline + newline + ...
    "* [Guide](nested/guide.md)" + newline );

end % createNestedDocs

function verifyOutputs( testCase, task, root, md )
%verifyOutputs  Check declarations against the intended publishing layout.

arguments ( Input )
    testCase(1, 1) matlab.unittest.TestCase
    task {mustBeA( task, "DocMakerTask" ), mustBeScalarOrEmpty}
    root(1, 1) string {mustBeFolder}
    md(1, :) string {mustBeFile}
end

[folders, names] = fileparts( md );
testCase.verifyEqual( task.Root, root )
testCase.verifyEqual( task.MarkdownFiles.absolutePaths(), md )
testCase.verifyEqual( task.HTMLFiles.paths(), fullfile( ...
    folders, names + ".html" ), "HTML must remain beside each source." )

% Check shared outputs under the resolved root
testCase.verifyEqual( task.XMLFiles.paths(), fullfile( root, ...
    ["info.xml", "helptoc.xml"] ) )
testCase.verifyEqual( task.Resources.paths(), fullfile( root, "resources" ) )
testCase.verifyEqual( task.SearchIndex.Pattern, ...
    fullfile( root, "helpsearch-v*" ) )

end % verifyOutputs

function verifyConvertedOutputs( testCase, task )
%verifyConvertedOutputs  Compare converter results with task declarations.

arguments ( Input )
    testCase(1, 1) matlab.unittest.TestCase
    task {mustBeA( task, "DocMakerTask" ), mustBeScalarOrEmpty}
end

% Let the converter infer the root for tasks in auto mode
args = {};
if task.RootMode == "manual"
    args = {"Root", task.Root};
end % if
[html, resources] = docconvert( task.MarkdownFiles.paths(), args{:} );
expectedHTML = task.HTMLFiles.paths();
testCase.assertEqual( numel( html ), numel( expectedHTML ) )
for index = 1:numel( html )
    testCase.verifyEqual( html(index), expectedHTML(index) )
end % for
testCase.verifyTrue( strcmp( resources, task.Resources.paths() ), ...
    "The converter must use the declared resources folder." )
testCase.verifyTrue( all( isfile( html ) ) )
testCase.verifyTrue( isfolder( resources ) )

end % verifyConvertedOutputs

function verifyGeneratedOutputs( testCase, task )
%verifyGeneratedOutputs  Check that every declared output was generated.

arguments ( Input )
    testCase(1, 1) matlab.unittest.TestCase
    task {mustBeA( task, "DocMakerTask" ), mustBeScalarOrEmpty}
end

testCase.verifyTrue( all( isfile( task.HTMLFiles.paths() ) ), ...
    "The task must generate every declared HTML file." )
testCase.verifyTrue( all( isfile( task.XMLFiles.paths() ) ), ...
    "The task must generate both declared XML indexes." )
testCase.verifyTrue( isfolder( task.Resources.paths() ), ...
    "The task must generate the declared resources folder." )

% Resolve the search index wildcard to a generated folder
database = task.SearchIndex.paths();
testCase.verifyNotEmpty( database, ...
    "The task must generate a database matching its search output." )
testCase.verifyTrue( all( isfolder( database ) ) )

end % verifyGeneratedOutputs

function writeText( file, text )
%writeText  Write a UTF-8 fixture file and close it on every path.

arguments ( Input )
    file(1, 1) string
    text(1, 1) string
end

fileID = fopen( file, "w", "n", "UTF-8" );
assert( fileID ~= -1, "docmaker:OperationFailed", ...
    "Unable to create fixture file %s.", file )
cleanup = onCleanup( @() fclose( fileID ) );
fprintf( fileID, "%s", text );

end % writeText
