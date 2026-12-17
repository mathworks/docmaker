classdef tAutomationExamples < matlab.unittest.TestCase
    %tAutomationExamples Tests for the build automation guide examples.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )
        function tAlternativeLayoutAndPackaging( testCase )
            testCase.assumeTrue( ~isMATLABReleaseOlderThan( "R2022b" ), ...
                "The build tool and temporary help indexing require R2022b or later." )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.WorkingFolderFixture() );
            root = string( fixture.Folder );
            repo = fileparts( fileparts( mfilename( "fullpath" ) ) );
            guide = fileread( fullfile( repo, "tbx", "docmakerdoc", "automation.md" ) );
            planSnippet = testCase.extractSnippet( guide, 'plan("doc").Inputs = docin' );
            taskSnippet = testCase.extractSnippet( guide, 'docin = c.Task.Inputs.Path' );
            packageSnippet = testCase.extractSnippet( guide, 'matlab.addons.toolbox.ToolboxOptions' );
            buildFile = fullfile( root, "guideBuild.m" );
            writelines( ["function plan = guideBuild()"; ...
                "plan = buildplan(localfunctions);"; planSnippet; "end"; taskSnippet], buildFile )
            testCase.createInputs( root )
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( fullfile( root, "doc" ) ) );

            % Avoid sharing the outer CI build's summary plugin state.
            plan = matlab.buildtool.Plan.load( buildFile );
            runner = matlab.buildtool.BuildRunner.withTextOutput();
            result = runner.run( plan, "doc" );
            testCase.assertFalse( result.Failed, ...
                "The initial documentation build must succeed." )

            testCase.verifyArtifacts( root )
            testCase.verifyPackaging( root, packageSnippet )

            % Rebuild into existing folders to catch accidental nesting.
            writelines( ["# Updated nested guide"; "[Home](../index.md)"], ...
                fullfile( root, "doc", "nested", "guide.md" ) )
            result = runner.run( plan, "doc" );
            testCase.assertFalse( result.Failed, ...
                "The documentation rebuild must succeed." )
            testCase.verifyArtifacts( root )
            nestedHtml = fileread( fullfile( root, "tbx", "docmakerdoc", "nested", "guide.html" ) );
            testCase.verifySubstring( nestedHtml, "Updated nested guide" )
            testCase.verifyFalse( isfolder( fullfile( root, "tbx", "docmakerdoc", ...
                "resources", "resources" ) ) )
        end
    end

    methods ( Access = private )
        function snippet = extractSnippet( testCase, guide, marker )
            tokens = regexp( guide, '(?s)```matlab\r?\n(.*?)\r?\n```', 'tokens' );
            snippets = string( cellfun( @(t)t{1}, tokens, "UniformOutput", false ) );
            snippet = snippets( contains( snippets, marker ) );
            testCase.assertEqual( numel( snippet ), 1, ...
                "Expected one runnable guide snippet containing " + marker )
        end

        function createInputs( ~, root )
            mkdir( fullfile( root, "doc", "nested" ) )
            mkdir( fullfile( root, "tbx" ) )
            writelines( ["# Example"; ""; "[Nested](nested/guide.md)"; ""; ...
                "```matlab"; "fprintf(""answer: %d"",6*7)"; "```"], ...
                fullfile( root, "doc", "index.md" ) )
            writelines( ["# Nested guide"; "[Home](../index.md)"], ...
                fullfile( root, "doc", "nested", "guide.md" ) )
            writelines( ["# Example Toolbox"; ""; "* [Home](index.md)"; ...
                "  * [Nested](nested/guide.md)"], fullfile( root, "doc", "helptoc.md" ) )
            writelines( "# Toolbox source", fullfile( root, "tbx", "README.md" ) )
            writelines( ["function value = example()"; "value = 42;"; "end"], ...
                fullfile( root, "tbx", "example.m" ) )
        end

        function verifyArtifacts( testCase, root )
            docout = fullfile( root, "tbx", "docmakerdoc" );
            files = fullfile( docout, ["index.html"; "nested/guide.html"; ...
                "helptoc.html"; "info.xml"; "helptoc.xml"; "resources/github-markdown.css"] );
            testCase.assertTrue( all( isfile( files ) ) )
            testCase.verifySubstring( fileread( files(1) ), "answer: 42" )
            testCase.verifySubstring( fileread( files(1) ), "highlight-output-matlab" )
            search = dir( fullfile( docout, "helpsearch-v*" ) );
            testCase.assertEqual( numel( search ), 1 )
            testCase.verifyTrue( search.isdir )
            testCase.verifyFalse( any( isfile( fullfile( root, "doc", ...
                ["index.html"; "nested/guide.html"; "info.xml"; "helptoc.xml"] ) ) ) )
            testCase.verifyFalse( isfolder( fullfile( root, "doc", "resources" ) ) )

            parser = matlab.io.xml.dom.Parser();
            parser.Configuration.AllowDoctype = true;
            for ii = 1:2
                doc = parser.parseFile( files(ii) );
                for tag = ["a", "link", "script"]
                    attribute = "href";
                    if tag == "script", attribute = "src"; end
                    nodes = doc.getElementsByTagName( tag );
                    for jj = 0:nodes.Length-1
                        target = string( nodes.item( jj ).getAttribute( attribute ) );
                        testCase.verifyTrue( isfile( fullfile( fileparts( files(ii) ), target ) ), target )
                    end
                end
            end
            toc = parser.parseFile( fullfile( docout, "helptoc.xml" ) );
            items = toc.getElementsByTagName( "tocitem" );
            testCase.assertEqual( items.Length, 2 )
            for ii = 0:items.Length-1
                target = string( items.item( ii ).getAttribute( "target" ) );
                testCase.verifyTrue( isfile( fullfile( docout, target ) ), target )
            end
        end

        function verifyPackaging( testCase, root, snippet )
            if isMATLABReleaseOlderThan( "R2023a" )
                testCase.log( 1, "ToolboxOptions requires R2023a; packaging check omitted." )
                return
            end
            writelines( ["function o = guidePackaging()"; snippet; "end"], ...
                fullfile( root, "guidePackaging.m" ) )
            options = guidePackaging();
            packaged = string( options.ToolboxFiles );
            testCase.verifyFalse( any( endsWith( packaged, ".md" ) ) )
            expected = fullfile( root, "tbx", ["example.m"; "docmakerdoc/index.html"; ...
                "docmakerdoc/nested/guide.html"; "docmakerdoc/info.xml"; ...
                "docmakerdoc/helptoc.xml"; "docmakerdoc/resources/github-markdown.css"] );
            testCase.verifyTrue( all( ismember( expected, packaged ) ) )
            testCase.verifyTrue( any( contains( packaged, "helpsearch-v" ) ) )
        end
    end
end
