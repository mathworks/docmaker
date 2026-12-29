classdef tdocrun < tDocMaker
    %tdocrun Tests for docrun.
    %
    %   Copyright 2026 The MathWorks, Inc.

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
    end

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

        function tLevelSevenIsolatesConsecutiveBlocks( testCase, batchHeading )
            md = fullfile( testCase.Folder, "Batching.md" );
            testCase.writeFile( md, batchHeading + join( ["```matlab", "x = 41;", "```", "", ...
                "```matlab", "fprintf('workspace=%d',exist('x','var'))", "```"], newline ) )
            html = docconvert( md, "Syntax", "off" );

            docrun( html, "Level", 6 )
            testCase.verifySubstring( fileread( html ), ">workspace=1</pre>" )
            docrun( html, "Level", 7 )
            testCase.verifySubstring( fileread( html ), ">workspace=0</pre>" )
        end % tLevelSevenIsolatesConsecutiveBlocks

        function tLevelSevenClosesOnlyBatchFigures( testCase )
            existing = figure( "Tag", "docrun-level7-existing" );
            testCase.addTeardown( @delete, existing );
            md = fullfile( testCase.Folder, "Figures.md" );
            testCase.writeFile( md, ["```matlab", "figure('Tag','docrun-level7-new');", ...
                "```", "", "```matlab", ...
                "fprintf('figures=%d,%d', isempty(findall(groot,'Tag','docrun-level7-new')), " + ...
                "~isempty(findall(groot,'Tag','docrun-level7-existing')))", "```"] )
            html = docconvert( md, "Syntax", "off" );

            docrun( html, "Level", 7 )

            testCase.verifySubstring( fileread( html ), ">figures=1,1</pre>" )
            testCase.verifyTrue( isgraphics( existing ) )
        end % tLevelSevenClosesOnlyBatchFigures

        function tRunsHtmlWithMixedCaseExtension( testCase )
            html = testCase.writeHtml( "Example.HTML" );

            files = docrun( html );

            testCase.verifyEqual( files, html )
            testCase.verifyTrue( contains( fileread( html ), "highlight-output-matlab" ) )
        end % tRunsHtmlWithMixedCaseExtension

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
            html = testCase.writeHtml( "Example.html" );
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
            html = testCase.writeHtml( "Example.html" );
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
            first = testCase.writeHtml( "run-z.html" );
            second = testCase.writeHtml( "run-a.html" );

            [log, files] = evalc( ...
                'docrun( first, fullfile( testCase.Folder, "run-*.html" ), first )' );

            testCase.verifyEqual( files, [first; second] )
            testCase.verifyEqual( count( log, first ), 1 )
            testCase.verifyEqual( count( log, second ), 1 )
        end % tRunsUniqueMatchesInInputOrder

    end % methods ( Test )

    methods ( Access = private )

        function html = writeHtml( testCase, name )
            html = fullfile( testCase.Folder, name );
            testCase.writeFile( html, ["<html><body>", ...
                '<div class="highlight-source-matlab"><pre>disp(17)</pre></div>', ...
                "</body></html>"] )
        end % writeHtml

        function writeFile( testCase, file, lines )
            fileID = fopen( file, "w" );
            testCase.assertNotEqual( fileID, -1, "Could not write " + file )
            fileCloser = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, '%s\n', lines );
        end % writeFile

    end % methods ( Access = private )

end % classdef
