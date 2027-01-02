classdef tMarkdownConversion < matlab.unittest.TestCase
    %tMarkdownConversion Tests for local Markdown conversion.
    %
    %   Copyright 2026-2027 The MathWorks, Inc.

    properties ( Constant )
        % Shared inputs for content and publication tests.
        OperatorSources = struct( ...
            'atan2', "\operatorname{atan2}(y,x)", ...
            'variance', "\operatorname{Var}(X)", ...
            'mse', "\operatorname{MSE}", ...
            'compatibleAtan2', "\mathop{\mathrm{atan2}}\nolimits(y,x)", ...
            'compatibleVariance', "\mathop{\mathrm{Var}}\nolimits(X)", ...
            'compatibleMse', "\mathop{\mathrm{MSE}}\nolimits" )
        LiteralCases = struct( ...
            'openingSpace', {{"$ x$", "$ x$"}}, ...
            'closingSpace', {{"$x $", "$x $"}}, ...
            'closingDigit', {{"$x$2", "$x$2"}}, ...
            'unmatchedOpening', {{"$x + y.", "$x + y."}}, ...
            'unmatchedClosing', {{"x + y$.", "x + y$."}}, ...
            'escapedPrices', {{"\$5, \$10.50, and \$1,234.56", ...
                "$5, $10.50, and $1,234.56"}}, ...
            'escapedDelimiters', {{"\$not math\$", "$not math$"}}, ...
            'escapedSubscripts', {{"\$x_i+y_j\$", "$x_i+y_j$"}}, ...
            'unescapedPrices', {{"$20,000 and $30,000", "$20,000 and $30,000"}} )
    end

    properties ( TestParameter )
        autolinkProtocol = struct( "mailto", "mailto", "xmpp", "xmpp" );
        alphanumericPrefix = struct( "letter", "x", "digit", "1" );
        mathMode = struct( 'off', "off", 'plain', "plain", 'typeset', "typeset" )
        unrenderedMode = struct( 'off', "off", 'plain', "plain" )
        operatorSource = tMarkdownConversion.OperatorSources
        literalCase = tMarkdownConversion.LiteralCases
        controlMode = struct( ...
            'off', {{"off", "$2390985 and $2+2$; $x$; $x$2", 0, 1}}, ...
            'plain', {{"plain", "$2390985 and $2+2$; $x$; $`x`$2", 0, 0}}, ...
            'typeset', {{"typeset", "$2390985 and 2+2; x; x2", 3, 0}} )
    end

    methods ( Test )

        function tNamedOperatorsRemainUnrendered( testCase, operatorSource, unrenderedMode )
            doc = docmaker.md2xml( "$" + operatorSource + "$", ...
                "MathMode", unrenderedMode );
            paragraph = doc.getElementsByTagName( "p" ).item( 0 );

            testCase.verifyEqual( string( paragraph.TextContent ), "$" + operatorSource + "$" )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).Length, 0 )
            testCase.verifyEqual( doc.getElementsByTagName( "code" ).Length, 0 )
        end

        function tNamedOperatorsPreserveTypesetSource( testCase, operatorSource )
            doc = docmaker.md2xml( "$" + operatorSource + "$", "MathMode", "typeset" );
            span = doc.getElementsByTagName( "span" ).item( 0 );

            testCase.assertNotEmpty( span )
            testCase.verifyEqual( string( span.TextContent ), operatorSource )
            testCase.verifyTrue( docmaker.hasclass( span, "math" ) )
            testCase.verifyEqual( string( span.getAttribute( "data-math-style" ) ), "inline" )
        end

        function tLiteralProbesInEveryMode( testCase, literalCase, mathMode )
            doc = docmaker.md2xml( literalCase{1}, "MathMode", mathMode );
            paragraph = doc.getElementsByTagName( "p" ).item( 0 );

            testCase.verifyEqual( string( paragraph.TextContent ), literalCase{2} )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).Length, 0 )
        end

        function tCurrencyAndMathControls( testCase, controlMode )
            doc = docmaker.md2xml( "$2390985 and $2+2$; $x$; $`x`$2", "MathMode", controlMode{1} );
            paragraph = doc.getElementsByTagName( "p" ).item( 0 );

            testCase.verifyEqual( string( paragraph.TextContent ), controlMode{2} )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).Length, controlMode{3} )
            testCase.verifyEqual( doc.getElementsByTagName( "code" ).Length, controlMode{4} )
        end

        function tUnmatchedDollarsStayWithinParagraphs( testCase, mathMode )
            doc = docmaker.md2xml( join( ["$x + y."; ""; "x + y$."], newline() ), ...
                "MathMode", mathMode );
            paragraphs = doc.getElementsByTagName( "p" );

            testCase.verifyEqual( paragraphs.Length, 2 )
            testCase.verifyEqual( string( paragraphs.item( 0 ).TextContent ), "$x + y." )
            testCase.verifyEqual( string( paragraphs.item( 1 ).TextContent ), "x + y$." )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).Length, 0 )
        end

        function tEscapedPricePreservesTypesetSource( testCase )
            source = "\text{price}=\$5";
            doc = docmaker.md2xml( "$" + source + "$", "MathMode", "typeset" );
            span = doc.getElementsByTagName( "span" ).item( 0 );

            testCase.assertNotEmpty( span )
            testCase.verifyEqual( string( span.TextContent ), source )
        end

        function tCompactMatrixPreservesRowSeparator( testCase )
            source = "\det\begin{pmatrix}a&b\\c&d\end{pmatrix}=ad-bc," + ...
                newline() + "\qquad" + newline() + "A\mathbf{v}=\lambda\mathbf{v}";
            doc = docmaker.md2xml( join( ["$$"; source; "$$"], newline() ), ...
                "MathMode", "typeset" );
            span = doc.getElementsByTagName( "span" ).item( 0 );

            testCase.assertNotEmpty( span )
            testCase.verifyEqual( string( span.TextContent ), newline() + source + newline() )
            testCase.verifyEqual( string( span.getAttribute( "data-math-style" ) ), "display" )
        end

        function tCmarkMexRejectsInvalidInputCount( testCase )

            testCase.verifyError( ...
                @() docmaker.cmarkmd2html(), ...
                "MATLAB:narginchk:notEnoughInputs" )
            testCase.verifyError( ...
                @() docmaker.cmarkmd2html( "test", true, "extra" ), ...
                "MATLAB:narginchk:tooManyInputs" )

        end % tCmarkMexRejectsInvalidInputCount

        function tCmarkMexRejectsInvalidInputType( testCase )

            testCase.verifyError( ...
                @() docmaker.cmarkmd2html( 42 ), ...
                "docmaker:InvalidValue" )

        end % tCmarkMexRejectsInvalidInputType

        function tCmarkMexRejectsTooManyOutputs( testCase )

            testCase.verifyError( ...
                @() testCase.callCmarkMexWithTwoOutputs(), ...
                "MATLAB:nargoutchk:tooManyOutputs" )

        end % tCmarkMexRejectsTooManyOutputs


        function tCmarkMexPreservesEmojiInsideFence( testCase )

            markdown = strjoin( [ ...
                "```matlab"; ...
                "```not-a-closer"; ...
                ":smile:"; ...
                "```" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )

        end % tCmarkMexPreservesEmojiInsideFence

        function tCmarkMexExpandsEmojiAfterFenceWithLfAndCrLf( testCase )

            lineEndings = { newline(), char( [13 10] ) };
            for ii = 1:numel( lineEndings )
                markdown = strjoin( [ ...
                    "```matlab"; ...
                    ":smile:"; ...
                    "```"; ...
                    ":smile:" ], lineEndings{ii} );
                html = string( docmaker.cmarkmd2html( markdown ) );

                testCase.verifyEqual( count( html, ":smile:" ), 1, ...
                    "The shortcode inside the code block must stay literal." )
                testCase.verifyTrue( contains( html, "😄" ), ...
                    "The shortcode after the code block must be expanded." )
            end

        end % tCmarkMexExpandsEmojiAfterFenceWithLfAndCrLf

        function tCmarkMexExpandsEmojiInTableWithLfAndCrLf( testCase )

            lineEndings = { newline(), char( [13 10] ) };
            for ii = 1:numel( lineEndings )
                markdown = strjoin( [ ...
                    "| emoji |"; ...
                    "| --- |"; ...
                    "| :smile: |" ], lineEndings{ii} );
                html = string( docmaker.cmarkmd2html( markdown ) );

                testCase.verifyTrue( contains( html, "😄" ), ...
                    "The shortcode in the table must be expanded." )
                testCase.verifyFalse( contains( html, ":smile:" ), ...
                    "The table must not contain an unexpanded shortcode." )
            end

        end % tCmarkMexExpandsEmojiInTableWithLfAndCrLf

        function tCmarkMexPreservesEmojiInsideMultilineCodeSpan( testCase )

            markdown = strjoin( [ ...
                "`code span starts"; ...
                ":smile:"; ...
                "code span ends`" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )

        end % tCmarkMexPreservesEmojiInsideMultilineCodeSpan

        function tCmarkMexPreservesEmojiInsideIndentedCode( testCase )

            html = string( docmaker.cmarkmd2html( "    :smile:" ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInsideIndentedCode

        function tCmarkMexPreservesEmojiInTildeFenceInBlockquote( testCase )

            markdown = strjoin( [ ...
                "> ~~~matlab"; ...
                "> :smile:"; ...
                "> ~~~" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInTildeFenceInBlockquote

        function tCmarkMexPreservesEmojiInTildeFenceInList( testCase )

            markdown = strjoin( [ ...
                "- ~~~matlab"; ...
                "  :smile:"; ...
                "  ~~~" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInTildeFenceInList

        function tCmarkMexPreservesEscapedEmojiShortcode( testCase )

            markdown = string( char( 92 ) ) + ":smile:";
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEscapedEmojiShortcode

        function tCmarkMexPreservesUnknownEmojiShortcode( testCase )

            html = string( docmaker.cmarkmd2html( ":not_a_real_emoji:" ) );

            testCase.verifyTrue( contains( html, ":not_a_real_emoji:" ) )

        end % tCmarkMexPreservesUnknownEmojiShortcode

        function tCmarkMexExpandsEmojiInsideHtmlText( testCase )

            markdown = "<span title="":smile:"">:smile:</span>";
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexExpandsEmojiInsideHtmlText

        function tCmarkMexPreservesEmojiInsideLinkDestination( testCase )

            html = string( docmaker.cmarkmd2html( ...
                "[link :smile:](path_(part):smile:)" ) );

            testCase.verifyTrue( contains( html, ":smile:" ) )
            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInsideLinkDestination

        function tCmarkMexPreservesEmojiInReferenceDestination( testCase )

            markdown = strjoin( [ ...
                "[link :smile:][id]"; ...
                ""; ...
                "[id]: https://example.com/:smile:" ], newline() );
            html = string( docmaker.cmarkmd2html( markdown ) );

            testCase.verifyTrue( contains( ...
                html, 'href="https://example.com/:smile:"' ) )
            testCase.verifyTrue( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInReferenceDestination

        function tCmarkMexPreservesEmojiInBareUrl( testCase )

            html = string( docmaker.cmarkmd2html( ...
                "https://example.com/:smile:" ) );

            testCase.verifyTrue( contains( ...
                html, 'href="https://example.com/:smile"' ) )
            testCase.verifyTrue( contains( html, ":smile" ) )
            testCase.verifyFalse( contains( html, "😄" ) )

        end % tCmarkMexPreservesEmojiInBareUrl

        function tCmarkMexAutolinksProtocolAtStart( testCase, autolinkProtocol )

            markdown = autolinkProtocol + ":user@example.com";
            doc = testCase.parseTestXml( docmaker.cmarkmd2html( markdown ) );
            links = doc.getElementsByTagName( "a" );
            testCase.assertEqual( links.getLength(), 1 )
            link = links.item( 0 );

            testCase.verifyEqual( string( link.getAttribute( "href" ) ), markdown )
            testCase.verifyEqual( string( link.TextContent ), markdown )

        end % tCmarkMexAutolinksProtocolAtStart

        function tCmarkMexAutolinksProtocolAfterPunctuation( testCase, autolinkProtocol )

            address = autolinkProtocol + ":user@example.com";
            markdown = "(" + address + ")";
            doc = testCase.parseTestXml( docmaker.cmarkmd2html( markdown ) );
            links = doc.getElementsByTagName( "a" );
            testCase.assertEqual( links.getLength(), 1 )
            link = links.item( 0 );

            testCase.verifyEqual( string( link.getAttribute( "href" ) ), address )
            testCase.verifyEqual( string( link.TextContent ), address )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "p" ).item( 0 ).TextContent ), markdown )

        end % tCmarkMexAutolinksProtocolAfterPunctuation

        function tCmarkMexSeparatesAlphanumericProtocolPrefix( ...
                testCase, autolinkProtocol, alphanumericPrefix )

            markdown = alphanumericPrefix + autolinkProtocol + ":user@example.com";
            doc = testCase.parseTestXml( docmaker.cmarkmd2html( markdown ) );
            links = doc.getElementsByTagName( "a" );
            testCase.assertEqual( links.getLength(), 1 )
            link = links.item( 0 );

            testCase.verifyEqual( string( link.getAttribute( "href" ) ), ...
                "mailto:user@example.com" )
            testCase.verifyEqual( string( link.TextContent ), "user@example.com" )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "p" ).item( 0 ).TextContent ), markdown )

        end % tCmarkMexSeparatesAlphanumericProtocolPrefix

        function tConvertsGitHubFlavoredMarkdown( testCase )

            markdown = strjoin( [ ...
                "# GFM"; ...
                ""; ...
                "| A | B |"; ...
                "| --- | --- |"; ...
                "| 1 | 2 |"; ...
                ""; ...
                "~~deleted~~"; ...
                ""; ...
                "- [ ] pending"; ...
                ""; ...
                "```matlab"; ...
                "x = magic( 5 )"; ...
                "```" ], newline );
            doc = docmaker.md2xml( markdown );

            testCase.verifyEqual( ...
                doc.getElementsByTagName( "table" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "del" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "input" ).getLength(), 1 )

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            code = pre.getFirstChild();
            testCase.verifyEqual( pre.getParentNode(), doc.getDocumentElement() )
            testCase.verifyEqual( string( code.getNodeName() ), "code" )
            testCase.verifyTrue( docmaker.hasclass( code, "language-matlab" ) )
            testCase.verifyEqual( ...
                string( code.TextContent ), "x = magic( 5 )" + newline )

        end % tConvertsGitHubFlavoredMarkdown

        function tFootnotesNumberAndLinkByFirstUse( testCase )
            markdown = join( [ ...
                "First[^note], then[^note-2], then the first again[^note]."
                ""
                "[^note-2]: Second note."
                ""
                "[^note]: First paragraph."
                ""
                "    Second paragraph." ], newline() );
            doc = docmaker.md2xml( markdown );

            notes = doc.getElementsByTagName( "li" );
            testCase.assertEqual( notes.Length, 2 )
            testCase.verifySubstring( string( notes.item( 0 ).TextContent ), ...
                "Second paragraph." )
            testCase.verifySubstring( string( notes.item( 1 ).TextContent ), ...
                "Second note." )
            testCase.verifyEqual( string( notes.item( 0 ).getAttribute( "id" ) ), "fn-1" )
            testCase.verifyEqual( string( notes.item( 1 ).getAttribute( "id" ) ), "fn-2" )

            anchors = docmaker.list2array( doc.getElementsByTagName( "a" ) );
            getID = @(anchor) string( anchor.getAttribute( "id" ) );
            getLink = @(anchor) string( anchor.getAttribute( "href" ) );
            testCase.assertNumElements( anchors, 6 )
            testCase.verifyEqual( arrayfun( getID, anchors(1:3) ), ...
                ["fnref-1"; "fnref-2"; "fnref-1-2"] )
            testCase.verifyEqual( arrayfun( @(anchor) string( anchor.TextContent ), ...
                anchors(1:3) ), ["1"; "2"; "1"] )
            testCase.verifyEqual( arrayfun( getLink, anchors ), ...
                ["#fn-1"; "#fn-2"; "#fn-1"; "#fnref-1"; "#fnref-1-2"; "#fnref-2"] )
        end

        function tFootnotesPreserveUndefinedReferencesAndCode( testCase )
            markdown = join( [ ...
                "Missing[^missing] and `[^literal]`."
                ""
                "```text"
                "[^literal]: fenced definition"
                "```"
                ""
                "[^literal]: Unused definition." ], newline() );
            doc = docmaker.md2xml( markdown );

            testCase.verifyEqual( doc.getElementsByTagName( "section" ).Length, 0 )
            element = doc.getDocumentElement();
            text = string( element.TextContent );
            testCase.verifySubstring( text, "Missing[^missing]" )
            testCase.verifySubstring( text, "[^literal]: fenced definition" )
            testCase.verifyFalse( contains( text, "Unused definition." ) )
            inlineCode = doc.getElementsByTagName( "code" ).item( 0 );
            testCase.verifyEqual( string( inlineCode.TextContent ), "[^literal]" )
        end

        function tFootnotesKeepLinkLabelsAndImageAltText( testCase )
            markdown = join( [ ...
                "![Diagram[^hidden]](diagram.png)"; ""
                "[Read[^first] the *guide*[^second]](guide.md) and [missing[^missing]](guide.md)."; ""
                "[^hidden]: Hidden note."; ""
                "[^second]: Second note."; ""
                "[^first]: First note." ], newline() );
            doc = docmaker.md2xml( markdown );

            image = doc.getElementsByTagName( "img" ).item( 0 );
            testCase.verifyEqual( string( image.getAttribute( "alt" ) ), "Diagram[^hidden]" )
            anchors = doc.getElementsByTagName( "a" );
            testCase.verifyEqual( string( anchors.item( 0 ).TextContent ), "Read the guide" )
            testCase.verifyEqual( anchors.item( 0 ).getElementsByTagName( "a" ).Length, 0 )
            testCase.verifyEqual( string( anchors.item( 1 ).getAttribute( "id" ) ), "fnref-1" )
            testCase.verifyEqual( string( anchors.item( 2 ).getAttribute( "id" ) ), "fnref-2" )
            testCase.verifyEqual( string( anchors.item( 3 ).TextContent ), "missing[^missing]" )
            testCase.verifyEqual( doc.getElementsByTagName( "li" ).Length, 2 )
            testCase.verifyFootnoteTargets( doc )
        end

        function tFootnotesFollowOnlyReachableDefinitions( testCase )
            markdown = join( [ ...
                "[^unused]: See the orphan[^orphan]."; ""
                "[^first]: First note cites a nested note[^nested] and itself[^first]."; ""
                "Body[^first], then a second reference[^body]."; ""
                "[^nested]: Nested note cites the first[^first]."; ""
                "[^orphan]: Orphan note."; ""
                "[^body]: Body-only note." ], newline() );
            doc = docmaker.md2xml( markdown );

            notes = doc.getElementsByTagName( "li" );
            testCase.assertEqual( notes.Length, 3 )
            testCase.verifySubstring( string( notes.item( 0 ).TextContent ), "First note" )
            testCase.verifySubstring( string( notes.item( 1 ).TextContent ), "Body-only note" )
            testCase.verifySubstring( string( notes.item( 2 ).TextContent ), "Nested note" )
            testCase.verifyFootnoteTargets( doc )
        end

        function tFootnoteContentAcrossMathModes( testCase, mathMode )
            markdown = join( [ ...
                "See the note[^measurement]."
                ""
                "[^measurement]: $x$ :smile: [details](guide.md#details)." ], newline() );
            doc = docmaker.md2xml( markdown, "MathMode", mathMode );

            section = doc.getElementsByTagName( "section" ).item( 0 );
            testCase.assertNotEmpty( section )
            testCase.verifyTrue( section.hasAttribute( "data-footnotes" ) )
            testCase.verifySubstring( string( section.TextContent ), "😄 details." )
            details = section.getElementsByTagName( "a" ).item( 0 );
            testCase.verifyEqual( string( details.getAttribute( "href" ) ), "guide.md#details" )
            testCase.verifyEqual( section.getElementsByTagName( "span" ).Length, ...
                double( mathMode == "typeset" ) )
        end

        function tHtml2xmlClosesVoidTagsWithoutNormalizingCode( testCase )

            html = ...
                "<p>before<br>after<img src=""image.png""></p>" + ...
                "<pre><code class=""language-matlab"">x = 1&#10;</code></pre>";
            doc = docmaker.html2xml( html );

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            code = pre.getFirstChild();
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "br" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "img" ).getLength(), 1 )
            testCase.verifyEqual( pre.getParentNode(), doc.getDocumentElement() )
            testCase.verifyEqual( string( code.getNodeName() ), "code" )
            testCase.verifyTrue( docmaker.hasclass( code, "language-matlab" ) )
            testCase.verifyTrue( endsWith( ...
                string( code.TextContent ), newline() ) )

        end % tHtml2xmlClosesVoidTagsWithoutNormalizingCode

        function tMd2xmlPreservesEscapedDollar( testCase )

            markdown = "literal \$5";
            doc = docmaker.md2xml( markdown, "MathMode", "typeset" );

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "literal $5" )

        end % tMd2xmlPreservesEscapedDollar



        function tMd2xmlPreservesPunctuationTextAndAttributes( testCase )

            markdown = "Price ^5 [link](https://example.test/a^b) `^x^`";
            doc = docmaker.md2xml( markdown );

            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "p" ).item( 0 ).TextContent ), ...
                "Price ^5 link ^x^" )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "a" ).item( 0 ).getAttribute( "href" ) ), ...
                "https://example.test/a%5Eb" )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "code" ).item( 0 ).TextContent ), "^x^" )

        end % tMd2xmlPreservesPunctuationTextAndAttributes

        function tConvertsImageMarkdownFixture( testCase )

            testsFolder = fileparts( mfilename( "fullpath" ) );
            markdownFile = fullfile( testsFolder, "ImageTest.md" );
            markdown = string( fileread( markdownFile ) );
            doc = docmaker.md2xml( markdown );

            img = doc.getElementsByTagName( "img" ).item( 0 );
            testCase.verifyEqual( ...
                string( img.getAttribute( "src" ) ), "ImageTest.png" )
            testCase.verifyEqual( ...
                string( img.getAttribute( "alt" ) ), "Cluster State" )

        end % tConvertsImageMarkdownFixture

    end % methods ( Test )

    methods ( Access = private )

        function verifyFootnoteTargets( testCase, doc )
            anchors = docmaker.list2array( doc.getElementsByTagName( "a" ) );
            notes = docmaker.list2array( doc.getElementsByTagName( "li" ) );
            getID = @(node) string( node.getAttribute( "id" ) );
            targets = [arrayfun( getID, anchors ); arrayfun( getID, notes )];
            targets(targets == "") = [];

            links = arrayfun( @(anchor) string( anchor.getAttribute( "href" ) ), anchors );
            fragments = extractAfter( links(startsWith( links, "#fn" )), "#" );
            testCase.verifyEqual( numel( unique( targets ) ), numel( targets ) )
            testCase.verifyEqual( sort( unique( fragments ) ), sort( targets ) )
        end

        function doc = parseTestXml( ~, html )

            parser = matlab.io.xml.dom.Parser();
            doc = parser.parseString( "<root>" + html + "</root>" );

        end % parseTestXml

        function callCmarkMexWithTwoOutputs( ~ )

            [~, ~] = docmaker.cmarkmd2html( "test" );

        end % callCmarkMexWithTwoOutputs

    end % methods

end % classdef
