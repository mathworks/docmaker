classdef tMatlabLinks < tDocMaker
    %tMatlabLinks Tests for cmark MATLAB hyperlinks.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tMarkdownPreservesCommands( testCase )

            commands = [
                "matlab:disp('hello world')"
                "matlab:disp('hello%20world%25')"
                "matlab:disp('a&b');disp(""quoted"")"
                "MATLAB:disp('a#b?c')"
                "matlab:disp('" + string( char( 955 ) ) + "')"
            ];
            for ii = 1:numel( commands )
                % HTML entities are Markdown syntax, not command text.
                destination = replace( commands(ii), "&", "&amp;" );
                markdown = "[**Open**](<" + destination + ">)";
                doc = docmaker.md2xml( markdown );
                anchor = doc.getElementsByTagName( "a" ).item( 0 );
                testCase.verifyEqual( ...
                    string( anchor.getAttribute( "href" ) ), ...
                    commands(ii), "MATLAB commands must remain exact." )
                testCase.verifyEqual( ...
                    anchor.getElementsByTagName( "strong" ).Length, 1 )
            end

        end % tMarkdownPreservesCommands

        function tReferenceLinksPreserveCommandsAndTitles( testCase )

            markdown = strjoin( [
                "[Open][example] and [again][example]"
                ""
                "[example]: <matlab:disp('hello world')> " + ...
                    """Example title"""
            ], newline() );
            doc = docmaker.md2xml( markdown );
            anchors = doc.getElementsByTagName( "a" );
            testCase.verifyEqual( anchors.Length, 2 )
            for ii = 0:1
                anchor = anchors.item( ii );
                testCase.verifyEqual( ...
                    string( anchor.getAttribute( "href" ) ), ...
                    "matlab:disp('hello world')" )
                testCase.verifyEqual( ...
                    string( anchor.getAttribute( "title" ) ), ...
                    "Example title" )
            end

        end % tReferenceLinksPreserveCommandsAndTitles

        function tRawAnchorsPreserveAttributesAndFormatting( testCase )

            markdown = "Before <a href=""matlab:disp('a &amp; b')"" " + ...
                "title=""Example""><strong>Open</strong></a> after " + ...
                "<a href='matlab:disp(&quot;literal%20text&quot;)'>" + ...
                "Second</a>.";
            doc = docmaker.md2xml( markdown );
            anchors = doc.getElementsByTagName( "a" );
            testCase.assertEqual( anchors.Length, 2 )
            first = anchors.item( 0 );
            testCase.verifyEqual( ...
                string( first.getAttribute( "href" ) ), ...
                "matlab:disp('a & b')" )
            testCase.verifyEqual( ...
                string( first.getAttribute( "title" ) ), "Example" )
            testCase.verifyEqual( ...
                first.getElementsByTagName( "strong" ).Length, 1 )
            testCase.verifyEqual( ...
                string( anchors.item( 1 ).getAttribute( "href" ) ), ...
                "matlab:disp(""literal%20text"")" )
            testCase.verifyTrue( startsWith( ...
                string( doc.getDocumentElement().TextContent ), ...
                "Before Open after Second." ) )

        end % tRawAnchorsPreserveAttributesAndFormatting

        function tMultilineAnchorsAvoidTokenCollisions( testCase )

            markdown = strjoin( [
                "DOCMAKER_MATLAB_ANCHOR_1_END"
                ""
                "<a"
                "    href=""matlab:disp('hello world')"">"
                "<em>Open</em>"
                "</a>"
            ], newline() );
            doc = docmaker.md2xml( markdown );
            anchors = doc.getElementsByTagName( "a" );
            testCase.assertEqual( anchors.Length, 1 )
            testCase.verifyEqual( ...
                string( anchors.item( 0 ).getAttribute( "href" ) ), ...
                "matlab:disp('hello world')" )
            testCase.verifyTrue( contains( ...
                string( doc.getDocumentElement().TextContent ), ...
                "DOCMAKER_MATLAB_ANCHOR_1_END" ) )

        end % tMultilineAnchorsAvoidTokenCollisions

        function tCodeAndCommentsAreNotProtected( testCase )

            anchor = "<a href=""matlab:disp('hello')"">Open</a>";
            examples = [
                "`" + anchor + "`"
                "    " + anchor
                "<!-- " + anchor + " -->"
                "\" + anchor
                "```html" + newline() + anchor + newline() + "```"
                "> ~~~html" + newline() + "> " + anchor + ...
                    newline() + "> ~~~"
                "- ```html" + newline() + "  " + anchor + ...
                    newline() + "  ```"
            ];
            for ii = 1:numel( examples )
                [markdown, token, source] = ...
                    docmaker.matlabanchorpre( examples(ii) );
                testCase.verifyEqual( markdown, examples(ii) )
                testCase.verifyEmpty( token )
                testCase.verifyEmpty( source )
            end

        end % tCodeAndCommentsAreNotProtected

        function tMalformedAndOrdinaryHtmlAreNotProtected( testCase )

            examples = [
                "<a href=""matlab:disp('hello')"">Unclosed"
                "<a href=""https://example.com"">Ordinary</a>"
                "<a href=""matlab:disp('a&b')"">Invalid entity</a>"
                "<script>" + ...
                    "<a href=""matlab:disp('hello')"">Open</a>" + ...
                    "</script>"
            ];
            for ii = 1:numel( examples )
                [markdown, token] = ...
                    docmaker.matlabanchorpre( examples(ii) );
                testCase.verifyEqual( markdown, examples(ii) )
                testCase.verifyEmpty( token )
            end

        end % tMalformedAndOrdinaryHtmlAreNotProtected

        function tRewritingSkipsMatlabCommands( testCase )

            doc = docmaker.html2xml( ...
                "<a href=""MATLAB:README.md"">Command</a>" + ...
                "<a href=""README.md#section"">Document</a>" );
            docmaker.replacelinks( doc, ".md", ".html" )
            anchors = doc.getElementsByTagName( "a" );
            testCase.verifyEqual( ...
                string( anchors.item( 0 ).getAttribute( "href" ) ), ...
                "MATLAB:README.md" )
            testCase.verifyEqual( ...
                string( anchors.item( 1 ).getAttribute( "href" ) ), ...
                "README.html#section" )

        end % tRewritingSkipsMatlabCommands

        function tOrdinaryMarkdownLinksKeepUrlEncoding( testCase )

            html = string( docmaker.cmarkmd2html( ...
                "[Ordinary](<https://example.com/hello world>)" ) );
            testCase.verifyTrue( contains( html, "hello%20world" ) )

        end % tOrdinaryMarkdownLinksKeepUrlEncoding

        function tPublishedHtmlPreservesCommandText( testCase )

            markdownFile = fullfile( testCase.Folder, "MatlabLinks.md" );
            writelines( [
                "[Spaces](<matlab:disp('hello world')>)"
                ""
                "<a href=""matlab:disp('hello%20world')"">Literal</a>"
            ], markdownFile )
            htmlFile = docconvert( markdownFile, ...
                "Root", testCase.Folder, "Converter", "cmark" );
            html = string( fileread( htmlFile ) );
            testCase.verifyTrue( contains( html, ...
                "href=""matlab:disp('hello world')""" ) )
            testCase.verifyTrue( contains( html, ...
                "href=""matlab:disp('hello%20world')""" ) )

        end % tPublishedHtmlPreservesCommandText

    end % methods ( Test )

end % classdef
