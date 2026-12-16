classdef tDocMakerTask < matlab.unittest.TestCase
    %tDocMakerTask Tests for DocMakerTask.
    %
    %   Copyright 2026 The MathWorks, Inc.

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
        OutputName = {"HTMLFiles", "XMLFiles", ...
            "Resources", "SearchIndex"}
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

            md = fullfile( testCase.TestsFolder, testCase.TestFile );
            testCase.Task = DocMakerTask( md, ...
                "Theme", "light", ...
                "FigureTheme", "light", ...
                "FigureSize", [600, 400] );

        end % setupTask

    end % methods ( TestMethodSetup )

    methods ( Test )

        function tTaskArgumentsAreSetCorrectly( testCase )

            % Write down the expected task inputs and outputs.
            md = fullfile( testCase.TestsFolder, testCase.TestFile );
            [~, name] = fileparts( testCase.TestFile );
            html = fullfile( testCase.TestsFolder, name + ".html" );
            xml = fullfile( testCase.TestsFolder, ...
                ["info.xml", "helptoc.xml"] );
            res = fullfile( testCase.TestsFolder, "resources" );
            ind = fullfile( testCase.TestsFolder, "helpsearch-v*" );

            % Check that the task arguments have been set correctly.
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

            sourceFolder = testCase.TestsFolder;
            taskFolder = tempname;
            mkdir( taskFolder )
            testCase.addTeardown( @() rmdir( taskFolder, "s" ) )
            copyfile( fullfile( sourceFolder, "LaTeXExample.md" ), taskFolder )

            markdownFile = fullfile( taskFolder, "LaTeXExample.md" );
            task = DocMakerTask( markdownFile, ...
                "Root", taskFolder, "MathMode", "typeset" );
            output = docconvert( task.MarkdownFiles.paths(), ...
                "Root", task.Root, "MathMode", task.MathMode );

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
                testCase.applyFixture( ...
                    matlab.unittest.fixtures.CurrentFolderFixture( ...
                    fileparts( root ) ) );
                configuredRoot = "docs";
            end % if
            task = DocMakerTask( md, "Root", configuredRoot );

            verifyOutputs( testCase, task, root, md )
            verifyConvertedOutputs( testCase, task )
            html = fileread( task.HTMLFiles.paths() );
            testCase.verifyTrue( contains( html, "Nested guide" ) )
            testCase.verifyTrue( contains( html, "../resources/" ), ...
                "Nested HTML must reference resources at the root." )

        end % tNestedRootMatchesGeneratedOutputs

        function tDefaultRootUsesNestedSourceFolder( testCase )

            [~, md] = createNestedDocs( testCase );
            root = fileparts( md );
            writeText( fullfile( root, "helptoc.md" ), ...
                "# Nested documentation" + newline + newline + ...
                "* [Guide](guide.md)" + newline );
            task = DocMakerTask( md );

            verifyOutputs( testCase, task, root, md )
            verifyConvertedOutputs( testCase, task )

        end % tDefaultRootUsesNestedSourceFolder

        function tDefaultRootUsesCommonAncestor( testCase )

            [root, md] = createNestedDocs( testCase );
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
            unrelated = fullfile( fileparts( root ), "unrelated" );
            mkdir( unrelated )

            testCase.verifyError( ...
                @() DocMakerTask( md, "Root", unrelated ), ...
                "docmaker:InvalidValue", ...
                "An explicit root must contain every source document." )
            testCase.verifyFalse( isfile( replace( md, ".md", ...
                ".html" ) ) )
            testCase.verifyFalse( isfolder( fullfile( root, ...
                "resources" ) ) )
            testCase.verifyFalse( isfolder( fullfile( unrelated, ...
                "resources" ) ) )

        end % tUnrelatedRootIsRejected

        function tExplicitOutputsOverrideDeclarations( testCase, ...
                OutputName )

            [root, md] = createNestedDocs( testCase );
            automatic = DocMakerTask( md, "Root", root );
            custom = fullfile( root, "custom-output" );
            task = DocMakerTask( md, "Root", root, OutputName, custom );
            names = ["HTMLFiles", "XMLFiles", ...
                "Resources", "SearchIndex"];
            fc = @matlab.buildtool.io.FileCollection.fromPaths;

            testCase.verifyEqual( task.(OutputName), fc( custom ) )
            for name = names(names ~= OutputName)
                testCase.verifyEqual( task.(name), automatic.(name) )
            end % for
            [html, resources] = docconvert( task.MarkdownFiles.paths(), ...
                "Root", task.Root );
            testCase.verifyEqual( html, automatic.HTMLFiles.paths() )
            testCase.verifyTrue( strcmp( resources, ...
                automatic.Resources.paths() ) )
            testCase.verifyFalse( ...
                isfile( custom ) || isfolder( custom ), ...
                "Output overrides must not redirect generation." )

        end % tExplicitOutputsOverrideDeclarations

        function tConfiguredInputsAndMetadataArePreserved( testCase )

            [root, md] = createNestedDocs( testCase );
            source = fullfile( testCase.TestsFolder, testCase.TestFile );
            task = DocMakerTask( source, "MarkdownFiles", md, ...
                "Root", root, "Description", "Custom documentation" );

            verifyOutputs( testCase, task, root, md )
            testCase.verifyEqual( task.Description, ...
                "Custom documentation" )

        end % tConfiguredInputsAndMetadataArePreserved

        function tIncrementalBuildAndCleanUseDeclaredOutputs( testCase )

            % Keep nested builds separate from outer CI summary reporting.
            pluginsVariable = ...
                "MW_MATLAB_BUILDTOOL_DEFAULT_PLUGINS_FCN_OVERRIDE";
            pluginsOverride = getenv( pluginsVariable );
            restorePlugins = onCleanup( ...
                @() setenv( pluginsVariable, pluginsOverride ) );
            setenv( pluginsVariable, "" )

            [root, md] = createNestedDocs( testCase );
            buildFile = fullfile( fileparts( root ), "buildfile.m" );
            source = [ ...
                "function plan = buildfile()"
                "plan = buildplan;"
                "root = fullfile( plan.RootFolder, ""docs"" );"
                "md = fullfile( root, ""nested"", ""guide.md"" );"
                "task = DocMakerTask( md, ""Root"", root );"
                "plan(""doc"") = matlab.buildtool.Task;"
                "plan(""doc"").Inputs = task.MarkdownFiles;"
                "plan(""doc"").Outputs = [task.HTMLFiles, ..."
                "    task.XMLFiles, task.Resources, task.SearchIndex];"
                "plan(""doc"").Actions = @generateDoc;"
                "plan(""clean"") = matlab.buildtool.tasks.CleanTask;"
                "end"
                "function generateDoc(context)"
                "root = fullfile( context.Plan.RootFolder, ""docs"" );"
                "docconvert( context.Task.Inputs.paths(), ..."
                "    ""Root"", root );"
                "% Controlled index artifacts avoid help registration."
                "files = fullfile( root, ..."
                "    [""info.xml"", ""helptoc.xml""] );"
                "for file = files"
                "    fileID = fopen( file, ""w"" );"
                "    cleanup = onCleanup( @() fclose( fileID ) );"
                "    fprintf( fileID, ""<fixture/>"" );"
                "    clear cleanup"
                "end"
                "database = fullfile( root, ""helpsearch-vfixture"" );"
                "if ~isfolder( database ), mkdir( database ), end"
                "end" ];
            writeText( buildFile, join( source, newline ) + newline );

            plan = matlab.buildtool.Plan.load( buildFile );
            task = DocMakerTask( md, "Root", root );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            verifyGeneratedOutputs( testCase, task )

            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyTrue( result.TaskResults.UpToDate, ...
                "An unchanged documentation task must be up to date." )

            writeText( md, "# Updated guide" + newline );
            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            html = fileread( task.HTMLFiles.paths() );
            testCase.verifyTrue( contains( html, "Updated guide" ) )

            testCase.verifyWarningFree( @() buildtool( "clean", ...
                "-buildFile", buildFile ) )
            testCase.verifyFalse( any( isfile( task.HTMLFiles.paths() ) ) )
            testCase.verifyFalse( any( isfile( task.XMLFiles.paths() ) ) )
            testCase.verifyFalse( isfolder( task.Resources.paths() ) )
            testCase.verifyEmpty( task.SearchIndex.paths() )
            testCase.verifyTrue( isfile( md ) )
            testCase.verifyTrue( isfile( fullfile( root, "helptoc.md" ) ) )

            plan = matlab.buildtool.Plan.load( buildFile );
            result = run( plan, "doc" );
            testCase.assertFalse( result.Failed )
            testCase.verifyFalse( result.TaskResults.UpToDate )
            verifyGeneratedOutputs( testCase, task )

        end % tIncrementalBuildAndCleanUseDeclaredOutputs

        function tExecutingTaskIsWarningFree( testCase )

            taskRunner = @() testCase.Task.buildDoc();
            tests = string( fileparts( mfilename( "fullpath" ) ) );
            html = fullfile( tests, "Example.html" );
            xml = fullfile( tests, "*.xml" );
            resources = fullfile( tests, "resources" );
            helpsearch = fullfile( tests, "helpsearch-v*" );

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

fc = @matlab.buildtool.io.FileCollection.fromPaths;
testCase.verifyEqual( task.MarkdownFiles, fc( md ) )
testCase.verifyEqual( task.HTMLFiles, fc( replace( md, ".md", ...
    ".html" ) ), "HTML must remain beside each Markdown source." )
testCase.verifyEqual( task.XMLFiles, fc( fullfile( root, ...
    ["info.xml", "helptoc.xml"] ) ) )
testCase.verifyEqual( task.Resources, fc( fullfile( root, ...
    "resources" ) ) )
testCase.verifyEqual( task.SearchIndex, fc( fullfile( root, ...
    "helpsearch-v*" ) ) )

end % verifyOutputs

function verifyConvertedOutputs( testCase, task )
%verifyConvertedOutputs  Compare converter results with task declarations.

arguments ( Input )
    testCase(1, 1) matlab.unittest.TestCase
    task {mustBeA( task, "DocMakerTask" ), mustBeScalarOrEmpty}
end

args = {};
if ~isempty( task.Root )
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
