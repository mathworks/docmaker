classdef tdocrun < tDocMaker
    %tdocrun Tests for docrun.
    %
    %   Copyright 2026 The MathWorks, Inc.

    properties ( Constant, Access = private )
        Source = "<pre><code class=""language-matlab"">disp(17)&#10;</code></pre>"
    end

    properties ( TestParameter )
        emptySelection = struct( ...
            'noInputs', @(~){}, ...
            'emptyArray', @(~){strings( 0, 1 )}, ...
            'unmatchedWildcard', @(folder){fullfile( folder, "*.html" )} )
        invalidSelection = struct( ...
            'missingLiteral', ["Missing.html", "docmaker:NotFound"], ...
            'wrongExtension', ["Example.md", "docmaker:InvalidValue"], ...
            'folderMatch', ["Folder*.html", "docmaker:InvalidValue"] )
        batchHeading = struct( 'sameHeading', "## Example" + newline + newline, ...
            'noHeadings', "" )
        headingBatch = struct( ...
            'wholeDocument', struct( 'level', 0, 'expected', [0 1 1 1 1 1 1 1 1 1 1] ), ...
            'levelTwo', struct( 'level', 2, 'expected', [0 0 0 0 0 1 1 0 0 0 1] ), ...
            'levelSeven', struct( 'level', 7, 'expected', zeros( 1, 11 ) ) )
        figureBatch = struct( ...
            'levelTwo', struct( 'level', 2, 'heading', "## Next batch" ), ...
            'levelSeven', struct( 'level', 7, 'heading', "" ) )
    end

    methods ( TestMethodSetup )

        function stubFigureCapture( testCase )
            stub = fullfile( testCase.Folder, "stub" );
            packageFolder = fullfile( stub, "+docmaker" );
            mkdir( packageFolder )
            % The stub always returns the same pixels. Testing changes to
            % an existing figure requires the stub to reflect those
            % changes.
            testCase.writeLines( fullfile( packageFolder, "capture.m" ), ...
                ["function x = capture(~)", "x = zeros(2, 2, 3, 'uint8');", "end"] )
            testCase.applyFixture( matlab.unittest.fixtures.PathFixture( stub ) );
        end % stubFigureCapture

    end % methods ( TestMethodSetup )

    methods ( Test )

        function tRunningModifiesHTMLFile( testCase )

            outputFile = docconvert( testCase.ExampleFile, ...
                "Root", testCase.Folder );
            copiedOutputFile = fullfile( testCase.Folder, ...
                "CopiedExample.html" );
            copyfile( outputFile, copiedOutputFile )
            docrun( outputFile, "FigureSize", [600; 400] )

            originalContents = fileread( copiedOutputFile );
            newContents = fileread( outputFile );
            testCase.verifyNotEqual( originalContents, newContents, ...
                "docrun did not modify the example HTML document." )
            
        end % tRunningModifiesHTMLFile

        function tHeadingBatchBoundaries( testCase, headingBatch )
            md = fullfile( testCase.Folder, "HeadingBatches.md" );
            headings = ["", "### First section", "# Introduction", "### Implied batch", ...
                "## Explicit batch", "### Child", "#### Descendant", "## Next batch", ...
                "## Sibling", "# New introduction", "# Another introduction"];
            block = [""; "```matlab"; "fprintf('batch=[%d]',exist('x','var')); x = 41;"; "```"; ""];
            sections = [headings; repmat( block, 1, numel( headings ) )];
            testCase.writeLines( md, sections(:) )
            html = docconvert( md, "Syntax", "off" );

            docrun( html, "Level", headingBatch.level )

            states = extractBetween( string( fileread( html ) ), ">batch=[", "]</pre>" );
            testCase.verifyEqual( str2double( states(:) ).', headingBatch.expected )
        end % tHeadingBatchBoundaries

        function tLevelSevenIsolatesConsecutiveBlocks( testCase, batchHeading )
            md = fullfile( testCase.Folder, "Batching.md" );
            testCase.writeLines( md, batchHeading + join( ["```matlab", "x = 41;", "```", "", ...
                "```matlab", "disp('skipped') ", "```", "", ...
                "```matlab", "fprintf('workspace=%d',exist('x','var'))", "```"], newline ) )
            html = docconvert( md, "Syntax", "off" );

            docrun( html, "Level", 6 )
            testCase.verifySubstring( fileread( html ), ">workspace=1</pre>" )
            docrun( html, "Level", 7 )
            output = fileread( html );
            testCase.verifySubstring( output, ">workspace=0</pre>" )
            testCase.verifyFalse( contains( output, ">skipped</pre>" ) )
        end % tLevelSevenIsolatesConsecutiveBlocks

        function tClosesOnlyBatchFigures( testCase, figureBatch )
            existing = figure( "Tag", "docrun-existing" );
            testCase.addTeardown( @delete, existing );
            testCase.addTeardown( @() delete( findall( groot, "Tag", "docrun-batch" ) ) );
            md = fullfile( testCase.Folder, "Figures.md" );
            testCase.writeLines( md, ["```matlab", ...
                "set(findall(groot,'Tag','docrun-existing'),'Name','Updated');", ...
                "figure('Tag','docrun-batch');", "```", "", figureBatch.heading, "", "```matlab", ...
                "fprintf('figures=%d,%d', isempty(findall(groot,'Tag','docrun-batch')), " + ...
                "~isempty(findall(groot,'Tag','docrun-existing')));", ...
                "figure('Tag','docrun-batch');", "```"] )
            html = docconvert( md, "Syntax", "off" );

            docrun( html, "Level", figureBatch.level )

            testCase.verifySubstring( fileread( html ), ">figures=1,1</pre>" )
            testCase.verifyEmpty( findall( groot, "Tag", "docrun-batch" ) )
            testCase.assertTrue( isgraphics( existing ) )
            testCase.verifyEqual( string( existing.Name ), "Updated" )
        end % tClosesOnlyBatchFigures

        function tRejectsStoredMixedCaseHtmlBeforeExecuting( testCase )
            [html, marker] = writeHtmlWithMarker( testCase );
            wrong = testCase.writeHtml( "Wrong.HTML", testCase.Source );
            original = fileread( html );

            testCase.verifyError( @() docrun( html, wrong ), "docmaker:InvalidValue" )
            testCase.verifyError( @() docrun( html, ...
                fullfile( testCase.Folder, "Wrong.*" ) ), "docmaker:InvalidValue" )
            testCase.verifyEqual( fileread( html ), original )
            testCase.verifyFalse( isfile( marker ) )
        end % tRejectsStoredMixedCaseHtmlBeforeExecuting

        function tChecksStoredHtmlExtensionForAliases( testCase )
            html = testCase.writeHtml( "Example.html", testCase.Source );
            testCase.writeHtml( "Wrong.HTML", testCase.Source );
            aliases = fullfile( testCase.Folder, ["example.HTML", "wrong.html"] );
            testCase.assumeTrue( all( isfile( aliases ) ), ...
                "The file system must accept alternate case." )

            testCase.verifyError( @() docrun( aliases(2) ), "docmaker:InvalidValue" )
            [log, files] = evalc( 'docrun( aliases(1), html )' );
            testCase.verifyEqual( files, html )
            testCase.verifyEqual( count( log, html ), 1 )
            testCase.verifySubstring( fileread( html ), 'class="docmaker-output"' )
        end % tChecksStoredHtmlExtensionForAliases

        function tRejectsUnverifiableFolderBeforeExecuting( testCase )
            testCase.assumeTrue( isunix(), "The test uses POSIX folder permissions." )
            parent = fullfile( testCase.Folder, "Restricted" );
            child = fullfile( parent, "Child" );
            mkdir( child )
            wrong = testCase.writeHtml( fullfile( "Restricted", "Child", "Hidden.html" ), ...
                testCase.Source );
            [html, marker] = writeHtmlWithMarker( testCase );
            parentArg = "'" + replace( parent, "'", "'\''" ) + "'";
            testCase.addTeardown( @() testCase.verifyEqual( ...
                system( "chmod u+r " + parentArg ), 0 ) );
            testCase.assertEqual( system( "chmod a-r " + parentArg ), 0 )
            testCase.assumeNotEqual( system( "ls " + parentArg + " 2>/dev/null" ), ...
                0, "The test requires an unlistable parent." )
            testCase.assertTrue( isfile( wrong ) )
            pattern = fullfile( child, "*.html" );
            [matched, verified] = docmaker.dir( pattern );
            testCase.verifyEqual( matched.file, wrong )
            testCase.verifyEqual( verified, [true false] )
            original = fileread( html );

            testCase.verifyError( @() docrun( html, pattern ), "docmaker:OperationFailed" )
            testCase.verifyEqual( fileread( html ), original )
            testCase.verifyFalse( isfile( marker ) )
        end % tRejectsUnverifiableFolderBeforeExecuting

        function tGroupsTextAndFiguresOnRerun( testCase )
            source = join( ["a = 42;", "disp(a)", ...
                "figure('Position',[100 100 250 180]); plot(1:5);", ...
                "figure('Position',[100 100 300 180]); bar(1:5);"], newline );
            html = testCase.writeHtml( "Figures.html", ...
                "<pre><code class=""sample language-matlab"">" + ...
                source + newline + "</code></pre>" );

            docrun( html )
            docrun( html )

            doc = matlab.io.xml.dom.Parser().parseFile( html );
            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            out = pre.getNextSibling();
            testCase.verifyEqual( string( out.getTagName() ), "div" )
            testCase.verifyEqual( string( out.getAttribute( "class" ) ), "docmaker-output" )
            testCase.verifyEmpty( out.getNextSibling() )
            children = out.getChildNodes();
            testCase.assertEqual( children.Length, 3 )
            text = children.node( 1 );
            testCase.verifyEqual( string( text.getTagName() ), "pre" )
            testCase.verifyEqual( strtrim( string( text.TextContent ) ), "42" )
            firstImage = children.node( 2 );
            secondImage = children.node( 3 );
            testCase.verifyEqual( string( firstImage.getTagName() ), "img" )
            testCase.verifyEqual( string( secondImage.getTagName() ), "img" )
            firstWidth = str2double( extractBetween( ...
                firstImage.getAttribute( "style" ), "width: ", "px" ) );
            secondWidth = str2double( extractBetween( ...
                secondImage.getAttribute( "style" ), "width: ", "px" ) );
            testCase.verifyLessThan( firstWidth, secondWidth )
        end % tGroupsTextAndFiguresOnRerun

        function tRemovesOutputWhenBlockBecomesSilent( testCase )
            html = testCase.writeHtml( "Silent.html", ...
                "<pre><code class=""language-matlab"">a = 17;&#10;</code></pre>" + ...
                "<div class=""docmaker-output""><pre>Old output</pre></div>" );

            docrun( html )

            testCase.verifyFalse( contains( fileread( html ), "docmaker-output" ) )
        end % tRemovesOutputWhenBlockBecomesSilent

        function tEmptySelection( testCase, emptySelection )
            args = emptySelection( testCase.Folder );
            windowStyle = get( 0, "DefaultFigureWindowStyle" );
            position = get( 0, "DefaultFigurePosition" );

            docrun( args{:} )
            html = docrun( args{:} );

            testCase.verifyEqual( html, strings( 0, 1 ) )
            testCase.verifyEqual( get( 0, "DefaultFigureWindowStyle" ), windowStyle )
            testCase.verifyEqual( get( 0, "DefaultFigurePosition" ), position )
        end % tEmptySelection

        function tRejectsInvalidSelection( testCase, invalidSelection )
            html = testCase.writeHtml( "Example.html", testCase.Source );
            originalContents = fileread( html );
            mkdir( fullfile( testCase.Folder, "Folder.html" ) )
            invalidPath = fullfile( testCase.Folder, invalidSelection(1) );
            windowStyle = get( 0, "DefaultFigureWindowStyle" );
            position = get( 0, "DefaultFigurePosition" );

            testCase.verifyError( @() docrun( html, invalidPath ), ...
                invalidSelection(2) )

            testCase.verifyEqual( fileread( html ), originalContents )
            testCase.verifyEqual( get( 0, "DefaultFigureWindowStyle" ), windowStyle )
            testCase.verifyEqual( get( 0, "DefaultFigurePosition" ), position )
        end % tRejectsInvalidSelection

        function tRejectsNonfiniteFigureSize( testCase )
            html = testCase.writeHtml( "Example.html", testCase.Source );
            windowStyle = get( 0, "DefaultFigureWindowStyle" );
            position = get( 0, "DefaultFigurePosition" );
            testCase.addTeardown( @() set( 0, ...
                "DefaultFigureWindowStyle", windowStyle, ...
                "DefaultFigurePosition", position ) )

            testCase.verifyError( @() docrun( html, "FigureSize", [Inf 400] ), ...
                "MATLAB:validators:mustBeFinite" )

            testCase.verifyEqual( get( 0, "DefaultFigureWindowStyle" ), windowStyle )
            testCase.verifyEqual( get( 0, "DefaultFigurePosition" ), position )
        end % tRejectsNonfiniteFigureSize

        function tRunsUniqueMatchesInInputOrder( testCase )
            first = testCase.writeHtml( "run-z.html", testCase.Source );
            second = testCase.writeHtml( "run-a.html", testCase.Source );

            [log, files] = evalc( ...
                'docrun( first, fullfile( testCase.Folder, "run-*.html" ), first )' );

            testCase.verifyEqual( files, [first; second] )
            testCase.verifyEqual( count( log, first ), 1 )
            testCase.verifyEqual( count( log, second ), 1 )
        end % tRunsUniqueMatchesInInputOrder

    end % methods ( Test )

    methods ( Access = private )

        function [html, marker] = writeHtmlWithMarker( testCase )
            marker = fullfile( testCase.Folder, "Executed.txt" );
            code = "fclose(fopen('" + replace( marker, "'", "''" ) + "','w'))";
            html = testCase.writeHtml( "Valid.html", ...
                replace( testCase.Source, "disp(17)", code ) );
        end % writeHtmlWithMarker

        function html = writeHtml( testCase, name, body )
            html = fullfile( testCase.Folder, name );
            testCase.writeLines( html, "<html><body>" + body + "</body></html>" )
        end % writeHtml

        function writeLines( testCase, file, lines )
            fileID = fopen( file, "w" );
            testCase.assertNotEqual( fileID, -1, "Could not write " + file )
            fileCloser = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, '%s\n', lines );
        end % writeLines

    end % methods ( Access = private )

end % classdef
