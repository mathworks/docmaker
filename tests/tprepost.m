classdef tprepost < matlab.unittest.TestCase
    %tprepost Tests for converter preprocessing and postprocessing.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )

        function tFindmathReturnsAlignedOutputs( testCase )

            markdown = "A $x$ then $$y^2$$.";
            [range, content, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [3 5; 12 18] )
            testCase.verifyEqual( content, ["x"; "y^2"] )
            testCase.verifyEqual( mathType, ["inline"; "display"] )

        end % tFindmathReturnsAlignedOutputs

        function tFindmathReturnsEmptyOutputs( testCase )

            [range, content, mathType] = docmaker.findmath( "no math" );

            testCase.verifyEqual( range, zeros( 0, 2 ) )
            testCase.verifyEqual( content, strings( 0, 1 ) )
            testCase.verifyEqual( mathType, strings( 0, 1 ) )

        end % tFindmathReturnsEmptyOutputs

        function tFindmathAcceptsEmptyMarkdown( testCase )

            [range, content, mathType] = docmaker.findmath( "" );

            testCase.verifyEqual( range, zeros( 0, 2 ) )
            testCase.verifyEqual( content, strings( 0, 1 ) )
            testCase.verifyEqual( mathType, strings( 0, 1 ) )

        end % tFindmathAcceptsEmptyMarkdown

        function tFindmathSeparatesCurrencyFromMath( testCase )

            markdown = "$2390985 and $2+2$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [14, 18] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathSeparatesCurrencyFromMath

        function tFindmathReconsidersInvalidClosers( testCase )

            markdown = "$bad $good$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [6, 11] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathReconsidersInvalidClosers

        function tFindmathRejectsInvalidInlineBoundaries( testCase )

            markdown = "$ x$" + newline() + newline() + ...
                "$x $" + newline() + newline() + "$x$2";
            [range, content, mathType] = docmaker.findmath( markdown );

            testCase.verifyEmpty( range )
            testCase.verifyEmpty( content )
            testCase.verifyEmpty( mathType )

        end % tFindmathRejectsInvalidInlineBoundaries

        function tFindmathAllowsDigitAfterDisplayMath( testCase )

            [range, ~, mathType] = docmaker.findmath( "$$x$$2" );

            testCase.verifyEqual( range, [1, 5] )
            testCase.verifyEqual( mathType, "display" )

        end % tFindmathAllowsDigitAfterDisplayMath

        function tFindmathPreservesMultilineInlineSource( testCase )

            markdown = "$a_i +" + newline() + " b_j +" + ...
                newline() + " c$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [1, numel( char( markdown ) )] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathPreservesMultilineInlineSource

        function tFindmathPreservesDisplaySourceWithCRLF( testCase )

            lineBreak = string( char( 13 ) ) + newline();
            markdown = "$$" + lineBreak + "\frac{a_i}{b_j}" + ...
                lineBreak + "$$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [1, numel( char( markdown ) )] )
            testCase.verifyEqual( mathType, "display" )

        end % tFindmathPreservesDisplaySourceWithCRLF

        function tFindmathRejectsBlankLinesWithinMath( testCase )

            markdown = "$a" + newline() + newline() + "b$" + ...
                newline() + newline() + "$$a" + newline() + ...
                " " + string( char( 9 ) ) + newline() + "b$$";
            [range, content, mathType] = docmaker.findmath( markdown );

            testCase.verifyEmpty( range )
            testCase.verifyEmpty( content )
            testCase.verifyEmpty( mathType )

        end % tFindmathRejectsBlankLinesWithinMath

        function tFindmathDoesNotCrossFencedCode( testCase )

            markdown = "$a" + newline() + "````text" + newline() + ...
                "code" + newline() + "`````" + newline() + "b$";
            [range, content, mathType] = docmaker.findmath( markdown );

            testCase.verifyEmpty( range )
            testCase.verifyEmpty( content )
            testCase.verifyEmpty( mathType )

        end % tFindmathDoesNotCrossFencedCode

        function tFindmathDisplayDoesNotCrossFencedCode( testCase )

            markdown = "$$a" + newline() + "~~~text" + newline() + ...
                "code" + newline() + "~~~" + newline() + "b$$";
            [range, content, mathType] = docmaker.findmath( markdown );

            testCase.verifyEmpty( range )
            testCase.verifyEmpty( content )
            testCase.verifyEmpty( mathType )

        end % tFindmathDisplayDoesNotCrossFencedCode

        function tFindmathBackslashDoesNotEscapeCodeCloser( testCase )

            markdown = "`$hidden$\` $visible$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [13, 21] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathBackslashDoesNotEscapeCodeCloser

        function tFindmathCodeSpanRequiresMatchingRun( testCase )

            markdown = "``$hidden$`still hidden`` $visible$";
            expectedStart = strfind( char( markdown ), '$visible$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 8] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathCodeSpanRequiresMatchingRun

        function tFindmathCodeSpanDoesNotCrossBlankLines( testCase )

            markdown = "`text" + newline() + newline() + ...
                "$x$" + newline() + "`";
            expectedStart = strfind( char( markdown ), '$x$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 2] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathCodeSpanDoesNotCrossBlankLines

        function tFindmathCodeSpanDoesNotCrossCodeBlocks( testCase )

            markdown = "`text" + newline() + "~~~" + newline() + ...
                "code" + newline() + "~~~" + newline() + ...
                "$x$" + newline() + "`";
            expectedStart = strfind( char( markdown ), '$x$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 2] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathCodeSpanDoesNotCrossCodeBlocks

        function tFindmathTabOnlyLineSeparatesIndentedCode( testCase )

            markdown = "text" + newline() + string( char( 9 ) ) + ...
                newline() + "    $hidden$" + newline() + ...
                newline() + "$visible$";
            expectedStart = strfind( char( markdown ), '$visible$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 8] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathTabOnlyLineSeparatesIndentedCode

        function tFindmathSkipsMixedIndentedCode( testCase )

            tab = string( char( 9 ) );
            markdown = " " + tab + " " + tab + "$hidden$" + ...
                newline() + newline() + "$visible$";
            expectedStart = strfind( char( markdown ), '$visible$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 8] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathSkipsMixedIndentedCode

        function tFindmathRequiresSufficientFenceCloser( testCase )

            markdown = "````text" + newline() + "$hidden$" + ...
                newline() + "```" + newline() + "$alsoHidden$" + ...
                newline() + "`````" + newline() + "$visible$";
            expectedStart = strfind( char( markdown ), '$visible$' );
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 8] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathRequiresSufficientFenceCloser

        function tFindmathRespectsDollarEscapeParity( testCase )

            markdown = "\$a\$ and \\$b$ and \\\$c\\\$ and \\\\$d$";
            expectedStart = [strfind( char( markdown ), '$b$' ); ...
                strfind( char( markdown ), '$d$' )];
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [expectedStart, expectedStart + 2] )
            testCase.verifyEqual( mathType, ["inline"; "inline"] )

        end % tFindmathRespectsDollarEscapeParity

        function tFindmathPreservesEscapedDollarInsideMath( testCase )

            markdown = "$a+\$b$";
            [range, ~, mathType] = docmaker.findmath( markdown );

            testCase.verifyEqual( range, [1, numel( char( markdown ) )] )
            testCase.verifyEqual( mathType, "inline" )

        end % tFindmathPreservesEscapedDollarInsideMath

        function tMathpreTokenizesEquations( testCase )

            markdown = ...
                "DOCMAKER_EQUATION_01 and $x_i$ and $$y^2$$";
            [actual, token, source, content, mathType] = ...
                docmaker.mathpre( markdown );

            testCase.verifyEqual( actual, ...
                "DOCMAKER_EQUATION_01 and " + ...
                "DOCMAKER_EQUATION_02 and " + ...
                "DOCMAKER_EQUATION_03" )
            testCase.verifyEqual( source, ["$x_i$"; "$$y^2$$"] )
            testCase.verifyEqual( content, ["x_i"; "y^2"] )
            testCase.verifyEqual( mathType, ["inline"; "display"] )
            testCase.verifyEqual( token, ...
                ["DOCMAKER_EQUATION_02"; "DOCMAKER_EQUATION_03"] )

        end % tMathpreTokenizesEquations

        function tMathpreReturnsExpressionOutputs( testCase )

            markdown = "$x_i + y_j$ and $$" + newline() + ...
                "\\frac{a_i}{b_j}" + newline() + "$$";
            [plain, token, source, content, mathType] = ...
                docmaker.mathpre( markdown );
            [typeset, token2, source2, content2, mathType2] = ...
                docmaker.mathpre( markdown );

            testCase.verifyEqual( mathType, ["inline"; "display"] )
            testCase.verifyEqual( content(1), "x_i + y_j" )
            testCase.verifyEqual( content(2), ...
                newline() + "\\frac{a_i}{b_j}" + newline() )
            testCase.verifyEqual( plain, typeset )
            testCase.verifyEqual( source, source2 )
            testCase.verifyEqual( content, content2 )
            testCase.verifyEqual( mathType, mathType2 )
            testCase.verifyEqual( token, token2 )
            testCase.verifyEqual( source(1), "$x_i + y_j$" )
            testCase.verifyEqual( source(2), ...
                "$$" + newline() + "\\frac{a_i}{b_j}" + newline() + "$$" )

        end % tMathpreReturnsExpressionOutputs

        function tMathpreSkipsCodeAndInvalidDelimiters( testCase )

            markdown = "$valid$ and `$inline$`" + newline() + newline() + ...
                "    $indented$" + newline() + newline() + ...
                "````text" + newline() + "$fenced$" + newline() + ...
                "````" + newline() + "$x$2" + newline() + newline() + ...
                "$ x$";
            [actual, ~, source] = docmaker.mathpre( markdown );

            testCase.verifyEqual( actual, ...
                "DOCMAKER_EQUATION_1 and `$inline$`" + ...
                newline() + newline() + "    $indented$" + ...
                newline() + newline() + "````text" + newline() + ...
                "$fenced$" + newline() + "````" + newline() + ...
                "$x$2" + newline() + newline() + "$ x$" )
            testCase.verifyEqual( source, "$valid$" )

        end % tMathpreSkipsCodeAndInvalidDelimiters

        function tMathpreMathNewlineRules( testCase )

            inline = "$a +" + newline() + " b +" + newline() + " c$";
            [inlinePmd, ~, inlineSource, inlineFormula] = ...
                docmaker.mathpre( inline );

            testCase.verifyEqual( inlinePmd, "DOCMAKER_EQUATION_1" )
            testCase.verifyEqual( inlineSource, inline )
            testCase.verifyEqual( inlineFormula, ...
                "a +" + newline() + " b +" + newline() + " c" )

            display = "$$" + newline() + "a = b" + newline() + ...
                newline() + "c = d" + newline() + "$$";
            [displayPmd, ~, displaySource] = docmaker.mathpre( display );

            testCase.verifyEqual( displayPmd, display )
            testCase.verifyEmpty( displaySource )

        end % tMathpreMathNewlineRules

        function tMathpreRespectsBackslashParity( testCase )

            markdown = ...
                "\$a\$ and \\$b$ and \\\$c\\\$ and \\\\$d$";
            [actual, ~, source] = docmaker.mathpre( markdown );

            testCase.verifyEqual( actual, ...
                "\$a\$ and \\DOCMAKER_EQUATION_01 and " + ...
                "\\\$c\\\$ and \\\\DOCMAKER_EQUATION_02" )
            testCase.verifyEqual( source, ["$b$"; "$d$"] )

        end % tMathpreRespectsBackslashParity

        function tMathpreTokensDoNotContainEachOther( testCase )

            markdown = join( repmat( "$x$", 1, 13 ), " " );
            [~, token] = docmaker.mathpre( markdown );
            token1 = "DOCMAKER_EQUATION_001";
            token11 = "DOCMAKER_EQUATION_011";

            testCase.verifyEqual( numel( token ), 13 )
            testCase.verifyTrue( any( token == token1 ) )
            testCase.verifyTrue( any( token == token11 ) )
            testCase.verifyTrue( any( token == "DOCMAKER_EQUATION_013" ) )
            testCase.verifyFalse( contains( token1, token11 ) )
            testCase.verifyFalse( contains( token11, token1 ) )

        end % tMathpreTokensDoNotContainEachOther

        function tMathpreExpandsTokenWidthForTotalCount( testCase )

            markdown = join( repmat( "$x$", 1, 1000 ), " " );
            [~, token, source] = docmaker.mathpre( markdown );

            testCase.verifyEqual( numel( token ), 1000 )
            testCase.verifyEqual( token(1), "DOCMAKER_EQUATION_0001" )
            testCase.verifyEqual( token(1000), "DOCMAKER_EQUATION_1000" )
            testCase.verifyEqual( source(1000), "$x$" )

        end % tMathpreExpandsTokenWidthForTotalCount

        function tMathpreLeavesEscapedDollarTextAlone( testCase )

            markdown = "literal \$5 and \$x\$";
            [actual, ~, source] = docmaker.mathpre( markdown );

            testCase.verifyEqual( actual, markdown )
            testCase.verifyEmpty( source )

        end % tMathpreLeavesEscapedDollarTextAlone

        function tGitlabpreWarnsOnceAndLeavesMarkdownUnchanged( testCase )

            markdown = "escaped \$5 and math $x$";
            actual = testCase.verifyWarning( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:UnsupportedOperation" );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreWarnsOnceAndLeavesMarkdownUnchanged

        function tGitlabpreWarnsForCurrency( testCase )

            markdown = "Price $5";
            actual = testCase.verifyWarning( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:UnsupportedOperation" );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreWarnsForCurrency

        function tGitlabpreLeavesOddBackslashRunsUnchanged( testCase )

            markdown = "one \$5 and three \\\$5";
            actual = testCase.verifyWarningFree( ...
                @() docmaker.gitlabpre( markdown ) );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreLeavesOddBackslashRunsUnchanged

        function tGitlabpreWarnsForTwoBackslashes( testCase )

            markdown = "two \\$5";
            actual = testCase.verifyWarning( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:UnsupportedOperation" );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreWarnsForTwoBackslashes

        function tGitlabpreWarnsForFourBackslashes( testCase )

            markdown = "four \\\\$5";
            actual = testCase.verifyWarning( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:UnsupportedOperation" );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreWarnsForFourBackslashes

        function tGitlabpreWarnsForDollarsInCodeAndUrls( testCase )

            markdown = "`$foo` [link](https://example.test/a$b)";
            actual = testCase.verifyWarning( ...
                @() docmaker.gitlabpre( markdown ), ...
                "docmaker:UnsupportedOperation" );
            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreWarnsForDollarsInCodeAndUrls

        function tGitlabpreLeavesDollarFreeMarkdownUnchanged( testCase )

            markdown = "price,; no dollar signs";
            actual = testCase.verifyWarningFree( ...
                @() docmaker.gitlabpre( markdown ) );

            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreLeavesDollarFreeMarkdownUnchanged

        function tGitlabpreLeavesPlainModeMarkdownUnchanged( testCase )

            markdown = "price $5 and $x$";
            actual = testCase.verifyWarningFree( ...
                @() docmaker.gitlabpre( markdown, "MathMode", "plain" ) );

            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreLeavesPlainModeMarkdownUnchanged

        function tGitlabprePlainSkipsCodeAndEscapedDollars( testCase )

            markdown = "Price \$5, `$x$`, and [link](https://example.test/$x$).";
            actual = testCase.verifyWarningFree( ...
                @() docmaker.gitlabpre( markdown, "MathMode", "plain" ) );

            testCase.verifyEqual( actual, markdown )

        end % tGitlabprePlainSkipsCodeAndEscapedDollars

        function tMathpreAvoidsTokenCollisions( testCase )

            markdown = "DOCMAKER_EQUATION_01 $x$ and $y$";
            [actual, ~, source] = docmaker.mathpre( markdown );

            testCase.verifyEqual( actual, ...
                "DOCMAKER_EQUATION_01 DOCMAKER_EQUATION_02 and DOCMAKER_EQUATION_03" )
            testCase.verifyEqual( source, ["$x$"; "$y$"] )

        end % tMathpreAvoidsTokenCollisions

        function tGitlabpreLeavesTypesetModeMarkdownUnchanged( testCase )

            markdown = "price $5 and $x$";
            actual = testCase.verifyWarningFree( ...
                @() docmaker.gitlabpre( markdown, "MathMode", "typeset" ) );

            testCase.verifyEqual( actual, markdown )

        end % tGitlabpreLeavesTypesetModeMarkdownUnchanged

        function tMathpostRestoresTokensAsXmlText( testCase )

            html = "<p>DOCMAKER_EQUATION_1</p>";
            source = "$x < y & z_i$";
            content = "x < y & z_i";
            mathType = "inline";
            token = "DOCMAKER_EQUATION_1";

            plainDoc = testCase.parseTestXml( html );
            docmaker.mathpost( plainDoc, token, source, content, mathType, ...
                "MathMode", "plain" )
            plainParagraph = plainDoc.getElementsByTagName( "p" ).item( 0 );

            typesetDoc = testCase.parseTestXml( html );
            docmaker.mathpost( typesetDoc, token, source, content, mathType, ...
                "MathMode", "typeset" )
            typesetParagraph = ...
                typesetDoc.getElementsByTagName( "p" ).item( 0 );

            testCase.verifyEqual( ...
                string( plainParagraph.TextContent ), source )
            testCase.verifyEqual( ...
                string( typesetParagraph.TextContent ), "x < y & z_i" )
            span = typesetParagraph.getElementsByTagName( "span" ).item( 0 );
            testCase.verifyEqual( string( span.getAttribute( "class" ) ), "math" )
            testCase.verifyEqual( ...
                string( span.getAttribute( "data-math-style" ) ), "inline" )

        end % tMathpostRestoresTokensAsXmlText

        function tMathpostTypesetPreservesContextAndAttributes( testCase )

            html = "<p title=""INLINE"">Before INLINE <em>outside</em> " + ...
                "DISPLAY after INLINE.</p><a href=""INLINE"">INLINE</a>" + ...
                "<!--DISPLAY-->";
            source = ["$x < y & z_i$"; "$$" + newline() + ...
                "a_i + b_j" + newline() + "$$"];
            content = ["x < y & z_i"; newline() + "a_i + b_j" + newline()];
            mathType = ["inline"; "display"];
            token = ["INLINE"; "DISPLAY"];
            doc = testCase.parseTestXml( html );
            docmaker.mathpost( doc, token, source, content, mathType, ...
                "MathMode", "typeset" )

            spans = doc.getElementsByTagName( "span" );
            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            link = doc.getElementsByTagName( "a" ).item( 0 );
            testCase.verifyEqual( spans.getLength(), 4 )
            testCase.verifyEqual( string( spans.item( 0 ).TextContent ), "x < y & z_i" )
            testCase.verifyEqual( string( spans.item( 1 ).TextContent ), ...
                newline() + "a_i + b_j" + newline() )
            testCase.verifyEqual( ...
                string( spans.item( 1 ).getAttribute( "data-math-style" ) ), "display" )
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "Before x < y & z_i outside " + newline() + ...
                "a_i + b_j" + newline() + " after x < y & z_i." )
            testCase.verifyEqual( paragraph.getElementsByTagName( "em" ).getLength(), 1 )
            testCase.verifyEqual( string( paragraph.getAttribute( "title" ) ), ...
                source(1) )
            testCase.verifyEqual( string( link.getAttribute( "href" ) ), ...
                source(1) )
            testCase.verifyEqual( ...
                string( doc.getDocumentElement().getLastChild().getData() ), ...
                source(2) )

        end % tMathpostTypesetPreservesContextAndAttributes

        function tMathpostLeavesUnrecognizedDollarEmphasis( testCase )

            markdown = "$ _x_ $ and *outside*";
            [protected, token, source, content, mathType] = ...
                docmaker.mathpre( markdown );
            doc = docmaker.html2xml( docmaker.cmarkmd2html( protected, 0 ) );
            docmaker.mathpost( doc, token, source, content, mathType, ...
                "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            emphasis = paragraph.getElementsByTagName( "em" );
            testCase.verifyEmpty( source )
            testCase.verifyEqual( ...
                string( paragraph.TextContent ), "$ x $ and outside" )
            testCase.verifyEqual( emphasis.getLength(), 2 )
            testCase.verifyEqual( ...
                string( emphasis.item( 0 ).TextContent ), "x" )

        end % tMathpostLeavesUnrecognizedDollarEmphasis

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
            docmaker.gitlabpost( doc )
            docmaker.gitlabpost( doc )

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

        function tGitlabpostPreservesPunctuationTextAndAttributes( testCase )

            html = ...
                "<p>Price ^5 <a href=""https://example.test/a^b"">" + ...
                "link</a> <code>^x^</code></p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            link = doc.getElementsByTagName( "a" ).item( 0 );
            code = doc.getElementsByTagName( "code" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "Price ^5 link ^x^" )
            testCase.verifyEqual( ...
                string( link.getAttribute( "href" ) ), ...
                "https://example.test/a^b" )
            testCase.verifyEqual( string( code.TextContent ), "^x^" )

        end % tGitlabpostPreservesPunctuationTextAndAttributes

        function tGitlabpostRestoresMathForOff( testCase )

            html = ...
                "<p>literal <span data-escaped-char=""true"">$</span>, " + ...
                "inline <span class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</span></p>" + ...
                "<p>display <span class=""js-render-math"" " + ...
                "data-math-style=""display"">x^2</span></p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc )

            paragraphs = doc.getElementsByTagName( "p" );
            testCase.verifyEqual( ...
                string( paragraphs.item( 0 ).TextContent ), ...
                "literal $, inline $x_i$" )
            testCase.verifyEqual( ...
                string( paragraphs.item( 1 ).TextContent ), ...
                "display $$x^2$$" )

        end % tGitlabpostRestoresMathForOff

        function tGitlabPlainRestoresExactSourceAsXmlText( testCase )

            html = "<p title=""INLINE"">INLINE <em>outside</em> " + ...
                "<span data-escaped-char=""true"">$</span></p>" + ...
                "<p>DISPLAY</p><a href=""INLINE"">link</a><!--DISPLAY-->";
            source = ["$`  x < y & \$5" + newline() + " z_i  `$"; ...
                "```math" + newline() + "a_i" + newline() + "```"];
            content = ["  x < y & \$5" + newline() + " z_i  "; ...
                "a_i" + newline()];
            mathType = ["inline"; "display"];
            token = ["INLINE"; "DISPLAY"];
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc, "MathMode", "plain" )
            docmaker.mathpost( doc, token, source, content, mathType, ...
                "MathMode", "plain" )

            paragraphs = doc.getElementsByTagName( "p" );
            testCase.verifyEqual( string( paragraphs.item( 0 ).TextContent ), ...
                source(1) + " outside $" )
            testCase.verifyEqual( string( paragraphs.item( 1 ).TextContent ), ...
                source(2) )
            testCase.verifyEqual( ...
                string( paragraphs.item( 0 ).getAttribute( "title" ) ), ...
                source(1) )
            testCase.verifyEqual( string( ...
                doc.getElementsByTagName( "a" ).item( 0 ).getAttribute( "href" ) ), ...
                source(1) )
            testCase.verifyEqual( string( ...
                doc.getDocumentElement().getLastChild().getData() ), source(2) )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).getLength(), 0 )
            testCase.verifyEqual( doc.getElementsByTagName( "em" ).getLength(), 1 )

        end % tGitlabPlainRestoresExactSourceAsXmlText

        function tGitlabpostPlainLeavesUnprotectedMarkdownEmphasis( testCase )

            html = "<p>$<em>x</em>$2</p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc, "MathMode", "plain" )

            testCase.verifyEqual( doc.getElementsByTagName( "em" ).getLength(), 1 )
            testCase.verifyEqual( ...
                string( doc.getElementsByTagName( "p" ).item( 0 ).TextContent ), "$x$2" )

        end % tGitlabpostPlainLeavesUnprotectedMarkdownEmphasis

        function tGitlabpostRestoresEscapedDollarForTypeset( testCase )

            html = ...
                "<p>literal <span data-escaped-char=""true"">$</span>, " + ...
                "inline <span class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</span></p>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( ...
                doc, "MathMode", "typeset" )

            paragraph = doc.getElementsByTagName( "p" ).item( 0 );
            testCase.verifyEqual( string( paragraph.TextContent ), ...
                "literal $, inline x_i" )
            span = paragraph.getElementsByTagName( "span" ).item( 0 );
            testCase.verifyEqual( string( span.getAttribute( "class" ) ), "math" )

        end % tGitlabpostRestoresEscapedDollarForTypeset

        function tGitlabpostTypesetNormalizesMathWrappers( testCase )

            html = "<p><code class=""js-render-math"" " + ...
                "data-math-style=""inline"">x_i</code> and " + ...
                "<span class=""js-render-math"" data-sourcepos=""1:1-1:8"" " + ...
                "data-math-style=""display"">`a_i + b_j`</span></p>" + ...
                "<pre class=""js-render-math"" data-math-style=""display"">" + ...
                "c_i" + newline() + "</pre>" + ...
                "<pre><code>$ordinary$</code></pre>";
            doc = testCase.parseTestXml( html );
            docmaker.gitlabpost( doc, "MathMode", "typeset" )

            spans = doc.getElementsByTagName( "span" );
            testCase.verifyEqual( spans.getLength(), 3 )
            testCase.verifyEqual( string( spans.item( 0 ).TextContent ), "x_i" )
            testCase.verifyEqual( string( spans.item( 1 ).TextContent ), "a_i + b_j" )
            testCase.verifyEqual( string( spans.item( 2 ).TextContent ), "c_i" + newline() )
            testCase.verifyEqual( string( spans.item( 1 ).getAttribute( "class" ) ), "math" )
            testCase.verifyEqual( ...
                string( spans.item( 2 ).getAttribute( "data-math-style" ) ), "display" )
            testCase.verifyEqual( ...
                string( spans.item( 1 ).getAttribute( "data-sourcepos" ) ), "1:1-1:8" )
            testCase.verifyEqual( doc.getElementsByTagName( "code" ).getLength(), 1 )
            testCase.verifyEqual( doc.getElementsByTagName( "pre" ).getLength(), 1 )
            testCase.verifyEqual( ...
                string( doc.getElementsByTagName( "code" ).item( 0 ).TextContent ), "$ordinary$" )

        end % tGitlabpostTypesetNormalizesMathWrappers

    end % methods ( Test )

    methods ( Access = private )

        function doc = parseTestXml( ~, html )

            parser = matlab.io.xml.dom.Parser();
            doc = parser.parseString( "<root>" + html + "</root>" );

        end % parseTestXml

    end % methods ( Access = private )

end % classdef
