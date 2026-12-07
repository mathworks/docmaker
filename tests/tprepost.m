classdef tprepost < matlab.unittest.TestCase
    %tprepost Tests for converter preprocessing and postprocessing.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tGithubpreChoosesCollisionFreeToken( testCase )

            markdown = "DOCMAKER_ESCAPED_DOLLAR and \$5";
            [actual, s] = docmaker.githubpre( markdown );

            testCase.verifyEqual( ...
                s.escapedDollarToken, "DOCMAKER_ESCAPED_DOLLARX" )
            testCase.verifyEqual( actual, ...
                "DOCMAKER_ESCAPED_DOLLAR and " + ...
                s.escapedDollarToken + "5" )

        end % tGithubpreChoosesCollisionFreeToken

        function tGithubpreReturnsEmptyTokenWithoutEscapedDollars( testCase )

            markdown = "literal $5";
            [actual, s] = docmaker.githubpre( markdown );

            testCase.verifyEqual( actual, markdown )
            testCase.verifyEqual( s.escapedDollarToken, "" )

        end % tGithubpreReturnsEmptyTokenWithoutEscapedDollars

        function tGitlabpreMasksDollarSignsWithComma( testCase )

            markdown = "price $5 and $x$";
            [actual, s] = docmaker.gitlabpre( markdown );

            testCase.verifyEqual( actual, "price ,5 and ,x," )
            testCase.verifyEqual( s.mathDollarPlaceholder, "," )

        end % tGitlabpreMasksDollarSignsWithComma

        function tGitlabpreUsesSemicolonWhenCommaOccurs( testCase )

            markdown = "price, $5 and $x$";
            [actual, s] = docmaker.gitlabpre( markdown );

            testCase.verifyEqual( actual, "price, ;5 and ;x;" )
            testCase.verifyEqual( s.mathDollarPlaceholder, ";" )

        end % tGitlabpreUsesSemicolonWhenCommaOccurs

        function tGitlabpreErrorsWhenNoPlaceholderIsAvailable( testCase )

            markdown = "price,; $5";
            testCase.verifyError( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:InvalidValue" )

        end % tGitlabpreErrorsWhenNoPlaceholderIsAvailable

        function tGitlabpreLeavesDollarFreeMarkdownUnchanged( testCase )

            markdown = "price,; no dollar signs";
            [actual, s] = docmaker.gitlabpre( markdown );

            testCase.verifyEqual( actual, markdown )
            testCase.verifyEqual( s.mathDollarPlaceholder, "" )

        end % tGitlabpreLeavesDollarFreeMarkdownUnchanged

        function tGitlabpreLeavesPlainModeMarkdownUnchanged( testCase )

            markdown = "price $5 and $x$";
            [actual, s] = docmaker.gitlabpre( ...
                markdown, "MathMode", "plain" );

            testCase.verifyEqual( actual, markdown )
            testCase.verifyEqual( s.mathDollarPlaceholder, "" )

        end % tGitlabpreLeavesPlainModeMarkdownUnchanged

        function tGithubpostRestoresDollarForOff( testCase )

            doc = testCase.parseTestXml( "<p>TOKEN</p>" );
            s = struct( "escapedDollarToken", "TOKEN" );
            docmaker.githubpost( doc, s );

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), "$" )

        end % tGithubpostRestoresDollarForOff

        function tGithubpostRestoresEscapedDollarForTypeset( testCase )

            doc = testCase.parseTestXml( "<p>TOKEN</p>" );
            s = struct( "escapedDollarToken", "TOKEN" );
            docmaker.githubpost( doc, s, "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), "\$" )

        end % tGithubpostRestoresEscapedDollarForTypeset

        function tGithubpostRestoresEmphasisOnlyInsideMath( testCase )

            html = ...
                "<p>$x<em>i</em>$ outside <em>bold</em></p>";
            doc = testCase.parseTestXml( html );
            s = struct( "escapedDollarToken", "" );
            docmaker.githubpost( doc, s, "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            emphasis = paragraph.getElementsByTagName( "em" );
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "$x_i_$ outside bold" )
            testCase.verifyEqual( emphasis.getLength(), 1 )
            testCase.verifyEqual( ...
                string( emphasis.item( 0 ).TextContent ), "bold" )

        end % tGithubpostRestoresEmphasisOnlyInsideMath

        function tGithubpostPreservesMatlabCodeBlocks( testCase )

            html = ...
                "<div class=""highlight highlight-source-matlab"">" + ...
                "<pre>x <span class=""pl-k"">=</span> " + ...
                "<span class=""pl-c1"">1</span></pre></div>" + ...
                "<pre lang=""text""><code>y = 2&#10;</code></pre>";
            doc = testCase.parseTestXml( html );
            s = struct( "escapedDollarToken", "" );
            docmaker.githubpost( doc, s )

            pres = doc.getElementsByTagName( "pre" );
            codes = doc.getElementsByTagName( "code" );
            testCase.verifyEqual( ...
                string( pres.item( 0 ).TextContent ), "x = 1" )
            testCase.verifyTrue( docmaker.hasclass( ...
                pres.item( 0 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyEqual( ...
                string( codes.item( 0 ).TextContent ), "y = 2" + newline() )
            testCase.verifyFalse( docmaker.hasclass( ...
                pres.item( 1 ).getParentNode(), "highlight-source-matlab" ) )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "span" ).getLength(), 2 )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "span" ).item( 0 ).getAttribute( "class" ) ), ...
                "pl-k" )

            docmaker.githubpost( doc, s )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "div" ).getLength(), 1 )

        end % tGithubpostPreservesMatlabCodeBlocks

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

        function tNormalizecodeRestrictsContainersAndPreservesGitlabSpans( testCase )

            html = ...
                "<div class=""extra markdown-code-block""><pre " + ...
                "class=""highlight language-matlab""><code>" + ...
                "<span class=""line"">x = 1&#10;</span></code></pre></div>" + ...
                "<div class=""markdown-code-block""><pre " + ...
                "class=""language-python""><code>y = 2&#10;</code></pre></div>" + ...
                "<div><pre class=""language-matlab""><code>" + ...
                "z = 3&#10;</code></pre></div>";
            doc = testCase.parseTestXml( html );
            docmaker.normalizecode( doc, "div", "markdown-code-block", ...
                "pre", "language-matlab" )

            divs = doc.getElementsByTagName( "div" );
            pres = doc.getElementsByTagName( "pre" );
            testCase.verifyEqual( divs.getLength(), 3 )
            testCase.verifyEqual( string( divs.item( 0 ).getAttribute( "class" ) ), ...
                "extra markdown-code-block highlight highlight-source-matlab" )
            testCase.verifyEqual( string( pres.item( 0 ).TextContent ), "x = 1" )
            testCase.verifyEqual( string( pres.item( 1 ).TextContent ), ...
                "y = 2" + newline() )
            testCase.verifyEqual( string( pres.item( 2 ).TextContent ), ...
                "z = 3" + newline() )
            testCase.verifyFalse( ...
                docmaker.hasclass( divs.item( 1 ), "highlight-source-matlab" ) )
            testCase.verifyFalse( ...
                docmaker.hasclass( divs.item( 2 ), "highlight-source-matlab" ) )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "span" ).item( 0 ).getAttribute( "class" ) ), ...
                "line" )

        end % tNormalizecodeRestrictsContainersAndPreservesGitlabSpans

        function tCmarkpostNormalizesCmarkCodeAndPreservesMathSource( testCase )

            html = ...
                "<p>$x_i$</p>" + ...
                "<pre><code class=""language-matlab"">x = 1&#10;</code></pre>" + ...
                "<pre><code class=""language-python"">y = 2&#10;</code></pre>";
            doc = testCase.parseTestXml( html );
            docmaker.cmarkpost( doc, "MathMode", "typeset" )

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

        function tGitlabpostNormalizesImagesAnchorsAndCode( testCase )

            html = ...
                "<p><a class=""empty""></a>" + ...
                "<img src=""data:image/gif;base64,abc"" " + ...
                "data-src=""image.png"" decoding=""async"" " + ...
                "class=""lazy border""/></p>" + ...
                "<div class=""markdown-code-block"">" + ...
                "<pre class=""highlight language-matlab"">" + ...
                "<code>x = 1&#10;</code></pre></div>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc, struct() )
            docmaker.gitlabpost( doc, struct() )

            image = doc.getElementsByTagName( "img" ).item( 0 );
            pre = doc.getElementsByTagName( "pre" ).item( 0 );
            code = doc.getElementsByTagName( "code" ).item( 0 );
            codeBlock = pre.getParentNode();
            testCase.verifyEqual( ...
                string( image.getAttribute( "src" ) ), "image.png" )
            testCase.verifyFalse( image.hasAttribute( "data-src" ) )
            testCase.verifyFalse( image.hasAttribute( "decoding" ) )
            testCase.verifyEqual( ...
                string( image.getAttribute( "class" ) ), "border" )
            testCase.verifyEqual( ...
                doc.getElementsByTagName( "a" ).getLength(), 0 )
            testCase.verifyTrue( ...
                docmaker.hasclass( codeBlock, "highlight" ) )
            testCase.verifyTrue( ...
                docmaker.hasclass( codeBlock, "highlight-source-matlab" ) )
            testCase.verifyEqual( ...
                string( codeBlock.getAttribute( "class" ) ), ...
                "markdown-code-block highlight highlight-source-matlab" )
            testCase.verifyEqual( ...
                string( code.TextContent ), "x = 1" )

        end % tGitlabpostNormalizesImagesAnchorsAndCode

        function tGitlabpostRestoresDollarPlaceholder( testCase )

            html = ...
                "<p>Price ,5 <a href=""https://example.test/a,b"">" + ...
                "link</a> <code>,x,</code></p>";
            doc = testCase.parseTestXml( html );
            s.mathDollarPlaceholder = ",";
            docmaker.gitlabpost( doc, s )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            link = doc.getElementsByTagName( "a" ).item( 0 );
            code = doc.getElementsByTagName( "code" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "Price $5 link $x$" )
            testCase.verifyEqual( ...
                string( link.getAttribute( "href" ) ), ...
                "https://example.test/a$b" )
            testCase.verifyEqual( string( code.TextContent ), "$x$" )

        end % tGitlabpostRestoresDollarPlaceholder

        function tGitlabpostRestoresMathForOff( testCase )

            html = ...
                "<p>literal <span data-escaped-char=""true"">$</span>, " + ...
                "inline <span class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</span></p>" + ...
                "<p>display <span class=""js-render-math"" " + ...
                "data-math-style=""display"">x^2</span></p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc, struct() )

            paragraphs = doc.getElementsByTagName( "p" );
            testCase.verifyEqual( ...
                string( paragraphs.item( 0 ).TextContent ), ...
                "literal $, inline $x_i$" )
            testCase.verifyEqual( ...
                string( paragraphs.item( 1 ).TextContent ), ...
                "display $$x^2$$" )

        end % tGitlabpostRestoresMathForOff

        function tGitlabpostRestoresEscapedDollarForTypeset( testCase )

            html = ...
                "<p>literal <span data-escaped-char=""true"">$</span>, " + ...
                "inline <span class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</span></p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( ...
                doc, struct(), "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "literal \$, inline $x_i$" )

        end % tGitlabpostRestoresEscapedDollarForTypeset

    end % methods ( Test )

    methods ( Access = private )

        function doc = parseTestXml( ~, html )

            parser = matlab.io.xml.dom.Parser();
            doc = parser.parseString( "<root>" + html + "</root>" );

        end % parseTestXml

    end % methods ( Access = private )

end % classdef
