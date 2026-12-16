classdef tMarkdownConversion < matlab.unittest.TestCase
    %tMarkdownConversion Tests for local Markdown conversion.
    %
    %   Copyright 2026 The MathWorks, Inc.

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

        function tNormalizecodeRemovesOnlyOneLfAndPreservesMarkup( testCase )

            html = ...
                "<pre><code class=""extra language-matlab"">" + ...
                "<span>x = 1&#10;&#10;</span><!--tail--></code></pre>" + ...
                "<pre><code class=""language-matlab"">x = 2 </code></pre>" + ...
                "<pre><code class=""language-matlab""/></pre>";
            doc = testCase.parseTestXml( html );
            docmaker.normalizecode( doc, "pre", "", "code", "language-matlab" )

            codes = doc.getElementsByTagName( "code" );
            testCase.verifyEqual( ...
                string( codes.item( 0 ).TextContent ), "x = 1" + newline() )
            testCase.verifyEqual( ...
                string( codes.item( 1 ).TextContent ), "x = 2 " )
            testCase.verifyEqual( string( codes.item( 2 ).TextContent ), "" )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "span" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "div" ).getLength(), 3 )

        end % tNormalizecodeRemovesOnlyOneLfAndPreservesMarkup

        function tCmarkpostNormalizesCmarkCodeAndPreservesMathSource( testCase )

            html = ...
                "<p>$x_i$</p>" + ...
                "<pre><code class=""language-matlab"">x = 1&#10;</code></pre>" + ...
                "<pre><code class=""language-python"">y = 2&#10;</code></pre>";
            doc = testCase.parseTestXml( html );
            docmaker.cmarkpost( doc )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            pres = doc.getElementsByTagName( "pre" );
            codes = doc.getElementsByTagName( "code" );
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "$x_i$" )
            testCase.verifyEqual( ...
                string( codes.item( 0 ).TextContent ), "x = 1" )
            testCase.verifyTrue( docmaker.hasclass( ...
                pres.item( 0 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyTrue( endsWith( ...
                string( codes.item( 1 ).TextContent ), newline() ) )
            testCase.verifyFalse( docmaker.hasclass( ...
                pres.item( 1 ).getParentNode(), "highlight-source-matlab" ) )

        end % tCmarkpostNormalizesCmarkCodeAndPreservesMathSource

        function tNormalizecodeRestrictsContainersAndPreservesAttributes( testCase )

            html = ...
                "<pre class=""extra selected"" data-example=""keep""><code " + ...
                "class=""language-matlab""><span class=""line"">" + ...
                "x = 1&#10;</span></code></pre>" + ...
                "<pre class=""selected""><code class=""language-python"">" + ...
                "y = 2&#10;</code></pre>" + ...
                "<pre><code class=""language-matlab"">z = 3&#10;</code></pre>";
            doc = testCase.parseTestXml( html );
            docmaker.normalizecode( doc, "pre", "selected", ...
                "code", "language-matlab" )

            pres = doc.getElementsByTagName( "pre" );
            testCase.verifyEqual( doc.getElementsByTagName( "div" ).getLength(), 1 )
            testCase.verifyTrue( docmaker.hasclass( ...
                pres.item( 0 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyEqual( string( pres.item( 0 ).TextContent ), "x = 1" )
            testCase.verifyEqual( string( ...
                pres.item( 0 ).getAttribute( "data-example" ) ), "keep" )
            testCase.verifyTrue( docmaker.hasclass( pres.item( 0 ), "extra" ) )
            testCase.verifyEqual( string( pres.item( 1 ).TextContent ), ...
                "y = 2" + newline() )
            testCase.verifyEqual( string( pres.item( 2 ).TextContent ), ...
                "z = 3" + newline() )
            testCase.verifyEqual( string( ...
                pres.item( 1 ).getParentNode().getNodeName() ), "root" )
            testCase.verifyEqual( string( ...
                pres.item( 2 ).getParentNode().getNodeName() ), "root" )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "span" ).item( 0 ).getAttribute( "class" ) ), ...
                "line" )

        end % tNormalizecodeRestrictsContainersAndPreservesAttributes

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
            testCase.verifyEqual( ...
                string( pre.getParentNode().getAttribute( "class" ) ), ...
                "highlight highlight-source-matlab" )
            testCase.verifyEqual( ...
                string( pre.TextContent ), "x = magic( 5 )" )

        end % tConvertsGitHubFlavoredMarkdown

        function tHtml2xmlPreservesHighlightedCode( testCase )

            html = strjoin( [ ...
                "<h1>Code</h1>"; ...
                "<div class=""highlight highlight-source-matlab"">" + ...
                "<pre>x <span class=""pl-k"">=</span> " + ...
                "<span class=""pl-c1"">1</span></pre></div>"; ...
                "<pre lang=""text""><code>y = 2" + newline() + ...
                "</code></pre>"; ...
                "<ul><li><input type=""checkbox"" disabled=""true"">task</li></ul>" ], ...
                newline() );
            doc = docmaker.html2xml( html );

            testCase.verifyEqual( ...
                doc.getElementsByTagName( "h1" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "input" ).getLength(), 1 )

            pres = doc.getElementsByTagName( "pre" );
            testCase.verifyTrue( docmaker.hasclass( ...
                pres.item( 0 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyFalse( docmaker.hasclass( ...
                pres.item( 1 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyEqual( ...
                string( doc.getElementsByTagName( "code" ).item( 0 ).TextContent ), ...
                "y = 2" + newline() )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "span" ).getLength(), 2 )

        end % tHtml2xmlPreservesHighlightedCode

        function tHtml2xmlClosesVoidTagsWithoutNormalizingCode( testCase )

            html = ...
                "<p>before<br>after<img src=""image.png""></p>" + ...
                "<pre><code class=""language-matlab"">x = 1&#10;</code></pre>";
            doc = docmaker.html2xml( html );

            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            parent = pre.getParentNode();
            code = doc.getElementsByTagName( "code" ).item( 0 );
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "br" ).getLength(), 1 )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "img" ).getLength(), 1 )
            testCase.verifyFalse( ...
                docmaker.hasclass( parent, "highlight-source-matlab" ) )
            testCase.verifyTrue( endsWith( ...
                string( code.TextContent ), newline() ) )

        end % tHtml2xmlClosesVoidTagsWithoutNormalizingCode

        function tMd2xmlPreprocessesAndPostprocessesCmark( testCase )

            markdown = "literal \$5";
            doc = docmaker.md2xml( markdown, "MathMode", "typeset" );

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "literal $5" )

        end % tMd2xmlPreprocessesAndPostprocessesCmark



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

        function doc = parseTestXml( ~, html )

            parser = matlab.io.xml.dom.Parser();
            doc = parser.parseString( "<root>" + html + "</root>" );

        end % parseTestXml

        function callCmarkMexWithTwoOutputs( ~ )

            [~, ~] = docmaker.cmarkmd2html( "test" );

        end % callCmarkMexWithTwoOutputs

    end % methods

end % classdef
