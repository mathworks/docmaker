classdef tAutomationExamples < matlab.unittest.TestCase
    %tAutomationExamples Tests for the build automation guide examples.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )
        function tAlternativeLayout( testCase )
            testCase.assumeTrue( ~isMATLABReleaseOlderThan( "R2023a" ), ...
                "Build task inputs and outputs require R2023a or later." )
            [root,~,plan,runner] = testCase.buildExample();
            testCase.verifyArtifacts( root )

            % Rebuild into existing folders to catch accidental nesting.
            writelines( ["# Updated nested guide"; "[Home](../index.md)"], ...
                fullfile( root, "doc", "nested", "guide.md" ) )
            result = runner.run( plan, "doc" );
            testCase.assertFalse( result.Failed, ...
                "The documentation rebuild must succeed." )
            testCase.verifyArtifacts( root )
            nestedHtml = fileread( fullfile( root, "tbx", "xyzdoc", "nested", "guide.html" ) );
            testCase.verifySubstring( nestedHtml, "Updated nested guide" )
            testCase.verifyFalse( isfolder( fullfile( root, "tbx", "xyzdoc", ...
                "resources", "resources" ) ) )
        end

        function tPackagingFileSelection( testCase )
            testCase.assumeTrue( ~isMATLABReleaseOlderThan( "R2023a" ), ...
                "ToolboxOptions requires R2023a or later." )
            [root,guide] = testCase.buildExample();
            snippet = testCase.extractSnippet( guide, 'matlab.addons.toolbox.ToolboxOptions' );
            sources = fullfile( root, "tbx", ...
                ["xyzdoc/helptoc.md"; "xyzdoc/nested/guide.md"] );
            writelines( "# Table of contents", sources(1) )
            writelines( "# Nested guide source", sources(2) )
            writelines( ["function o = guidePackaging(id)"; snippet; "end"], ...
                fullfile( root, "guidePackaging.m" ) )
            options = guidePackaging( "b8d06032-5f73-45f7-b9e1-cd2f4a7cb4d2" );
            packaged = string( options.ToolboxFiles );
            testCase.verifyEmpty( packaged( endsWith( packaged, ".md" ) ) )
            expected = fullfile( root, "tbx", ["xyz/example.m"; "xyzdoc/index.html"; ...
                "xyzdoc/nested/guide.html"; "xyzdoc/info.xml"; ...
                "xyzdoc/helptoc.xml"; "xyzdoc/resources/github-markdown.css"] );
            testCase.verifyEmpty( setdiff( expected, packaged ) )
            testCase.verifyTrue( any( contains( packaged, "helpsearch-v" ) ) )
        end
    end

    methods ( Access = private )
        function [root,guide,plan,runner] = buildExample( testCase )
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.WorkingFolderFixture() );
            root = string( fixture.Folder );
            repo = fileparts( fileparts( mfilename( "fullpath" ) ) );
            guide = fileread( fullfile( repo, "tbx", "docmakerdoc", "automation.md" ) );
            planSnippet = testCase.extractSnippet( guide, 'plan("doc").Inputs = docin' );
            taskSnippet = testCase.extractSnippet( guide, 'docin = c.Task.Inputs.Path' );
            buildFile = fullfile( root, "guideBuild.m" );
            writelines( ["function plan = guideBuild()"; ...
                "plan = buildplan(localfunctions);"; ...
                planSnippet; "end"; taskSnippet], buildFile )
            testCase.createInputs( root )
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( fullfile( root, "doc" ) ) );

            % This test verifies the buildfile shown in the guide, but the
            % test itself runs from the repository buildfile's "test" task
            % (buildtool('test')), including in CI. Calling buildtool here
            % would therefore run the example buildfile from inside another
            % active build. The nested build can interfere with the outer
            % build's summary plugin state.
            %
            % The workaround is to load the example plan and run it directly
            % with the lower-level BuildRunner API, instead of invoking
            % buildtool inside the test. This avoids interference with the
            % outer build's summary plugin state. The returned result also
            % lets the test report a normal assertion if the task fails.
            %
            % BuildRunner is unsupported and may change or be removed in a
            % future release. Revisit this when a supported way to isolate
            % nested builds is available.
            plan = matlab.buildtool.Plan.load( buildFile );
            runner = matlab.buildtool.BuildRunner.withTextOutput();
            result = runner.run( plan, "doc" );
            testCase.assertFalse( result.Failed, ...
                "The initial documentation build must succeed." )
        end

        function snippet = extractSnippet( testCase, guide, marker )
            tokens = regexp( guide, '(?s)```matlab\r?\n(.*?)\r?\n```', 'tokens' );
            snippets = string( cellfun( @(t)t{1}, tokens, "UniformOutput", false ) );
            snippet = snippets( contains( snippets, marker ) );
            testCase.assertEqual( numel( snippet ), 1, ...
                "Expected one runnable guide snippet containing " + marker )
        end

        function createInputs( ~, root )
            mkdir( fullfile( root, "doc", "nested" ) )
            mkdir( fullfile( root, "tbx", "xyz" ) )
            writelines( ["# XYZ Toolbox"; ""; "[Nested](nested/guide.md)"; ""; ...
                "```matlab"; "fprintf(""answer: %d"",6*7)"; "```"], ...
                fullfile( root, "doc", "index.md" ) )
            writelines( ["# Nested guide"; "[Home](../index.md)"], ...
                fullfile( root, "doc", "nested", "guide.md" ) )
            writelines( ["# XYZ Toolbox"; ""; "* [Home](index.md)"; ...
                "  * [Nested](nested/guide.md)"], fullfile( root, "doc", "helptoc.md" ) )
            writelines( "# XYZ Toolbox source", fullfile( root, "tbx", "README.md" ) )
            writelines( ["function value = example()"; "value = 42;"; "end"], ...
                fullfile( root, "tbx", "xyz", "example.m" ) )
        end

        function verifyArtifacts( testCase, root )
            docout = fullfile( root, "tbx", "xyzdoc" );
            files = fullfile( docout, ["index.html"; "nested/guide.html"; ...
                "helptoc.html"; "info.xml"; "helptoc.xml"; "resources/github-markdown.css"] );
            missing = files(~isfile( files ));
            testCase.assertTrue( isempty( missing ), ...
                "Missing generated artifacts: " + strjoin( missing, ", " ) )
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
            htmlFiles = dir( fullfile( docout, "**", "*.html" ) );
            htmlFiles = fullfile( string( {htmlFiles.folder} ), ...
                string( {htmlFiles.name} ) );
            for htmlFile = htmlFiles
                doc = parser.parseFile( htmlFile );
                for tag = ["a", "link", "script"]
                    attribute = "href";
                    if tag == "script", attribute = "src"; end
                    nodes = doc.getElementsByTagName( tag );
                    for jj = 0:nodes.Length-1
                        target = string( nodes.item( jj ).getAttribute( attribute ) );
                        testCase.verifyTrue( ...
                            isfile( fullfile( fileparts( htmlFile ), target ) ), ...
                            "Broken link in " + htmlFile + ": " + target )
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
    end
end
