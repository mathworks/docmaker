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

        function tRunsHtmlWithMixedCaseExtension( testCase )
            html = testCase.writeHtml( "Example.HTML", testCase.Source );

            files = docrun( html );

            testCase.verifyEqual( files, html )
            testCase.verifySubstring( fileread( html ), 'class="docmaker-output"' )
        end % tRunsHtmlWithMixedCaseExtension

        function tWarnsAndSkipsLegacyPages( testCase )
            legacySource = testCase.writeHtml( "OldSource.html", testCase.Source + ...
                "<div class=""highlight highlight-source-matlab""><pre>disp(1)</pre></div>" + ...
                "<div class=""highlight-output-matlab""><pre>1</pre></div>" );
            legacyOutput = testCase.writeHtml( "OldOutput.html", testCase.Source + ...
                "<div class=""highlight highlight-output-matlab""><pre>1</pre></div>" );
            current = testCase.writeHtml( "Current.html", testCase.Source );
            oldSourceContents = fileread( legacySource );
            oldOutputContents = fileread( legacyOutput );

            [log, files] = evalc( 'docrun( legacySource, legacyOutput, current )' );

            testCase.verifyEqual( files, current )
            testCase.verifyEqual( count( log, "Rerun docconvert" ), 2 )
            testCase.verifyEqual( count( log, legacySource ), 1 )
            testCase.verifyEqual( count( log, legacyOutput ), 1 )
            testCase.verifyEqual( fileread( legacySource ), oldSourceContents )
            testCase.verifyEqual( fileread( legacyOutput ), oldOutputContents )
            testCase.verifySubstring( fileread( current ), 'class="docmaker-output"' )
        end % tWarnsAndSkipsLegacyPages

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

        function html = writeHtml( testCase, name, body )
            html = fullfile( testCase.Folder, name );
            fileID = fopen( html, "w" );
            testCase.assertNotEqual( fileID, -1, "Could not write " + html )
            fileCloser = onCleanup( @() fclose( fileID ) );
            fprintf( fileID, '%s\n', "<html><body>" + body + "</body></html>" );
        end % writeHtml

    end % methods ( Access = private )

end % classdef
