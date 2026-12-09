classdef tMathExtension < matlab.unittest.TestCase
    %tMathExtension - Native math recognition and runtime conversion modes

    %   Copyright 2026 The MathWorks, Inc.

    properties ( TestParameter )
        inlineCase = struct( ...
            'subscripts', {{'$\dot{m}_{th} + \dot{m}_{out}$', ...
                '<p>$\dot{m}_{th} + \dot{m}_{out}$</p>'}}, ...
            'emphasis', {{'*outside* $*inside* + _inside_$', ...
                '<p><em>outside</em> $*inside* + _inside_$</p>'}}, ...
            'emoji', {{'$:smile:$', '<p>$:smile:$</p>'}}, ...
            'entities', {{'$a < b &amp; c > d$', ...
                '<p>$a &lt; b &amp;amp; c &gt; d$</p>'}}, ...
            'backticks', {{'$`x_i`$', '<p>$`x_i`$</p>'}}, ...
            'escapedInside', {{'$2+\$2$', '<p>$2+\$2$</p>'}}, ...
            'displaySpaces', {{'$$  x_i + *y*  $$2', ...
                '<p>$$  x_i + *y*  $$2</p>'}}, ...
            'multiple', {{'$x_i$ and $$y_j$$ and $z_k$', ...
                '<p>$x_i$ and $$y_j$$ and $z_k$</p>'}}, ...
            'openingSpace', {{'$ *x*$', '<p>$ <em>x</em>$</p>'}}, ...
            'closingSpace', {{'$*x* $', '<p>$<em>x</em> $</p>'}}, ...
            'closingDigit', {{'$*x*$2', '<p>$<em>x</em>$2</p>'}}, ...
            'currency', {{'$20,000 and $30,000', ...
                '<p>$20,000 and $30,000</p>'}}, ...
            'currencyThenMath', {{'$2390985 and $2+2$', ...
                '<p>$2390985 and $2+2$</p>'}}, ...
            'tripleDollars', {{'$$$*x*$$$', '<p>$$$<em>x</em>$$$</p>'}}, ...
            'emptyDisplay', {{'$$ $$', '<p>$$ $$</p>'}}, ...
            'unmatched', {{'$*x*', '<p>$<em>x</em></p>'}}, ...
            'codeSpan', {{'`$*x*$` $*y*$', ...
                '<p><code>$*x*$</code> $*y*$</p>'}}, ...
            'codeBackslashes', {{'`\$x\$`', '<p><code>\$x\$</code></p>'}}, ...
            'link', {{'[label $*x*$](https://example.com/$money)', ...
                '<p><a href="https://example.com/$money">label $*x*$</a></p>'}}, ...
            'image', {{'![formula $x_i$](image.png)', ...
                '<p><img src="image.png" alt="formula $x_i$" /></p>'}} )
        invalidFlag = {-1, 4, 1.5, NaN, Inf, complex(2,1), ...
            [], [true false], [0 1], "typeset"}
        literalMode = {true, 1, single(1), uint8(1), int64(1)}
        structuredCase = struct( ...
            'inline', {{'$x_i + *y*$', 'inline', 'x_i + *y*'}}, ...
            'display', {{'$$  x_i + *y*  $$', 'display', '  x_i + *y*  '}}, ...
            'escapedDollar', {{'$2+\$2$', 'inline', '2+\$2'}}, ...
            'entities', {{'$a < b &amp; c > d$', 'inline', ...
                'a &lt; b &amp;amp; c &gt; d'}}, ...
            'backticks', {{'$`x_i`$', 'inline', 'x_i'}}, ...
            'unicode', {{'$α_i + β_j$', 'inline', 'α_i + β_j'}} )
        fence = {"```", "````", "~~~", "~~~~"}
        lineEnding = {newline(), char([13 10])}
        delimitedMode = {1, 2}
        escapedNumericMode = {2, single(2), uint8(2), int64(2)}
        outputCase = struct( ...
            'off', {{0, '<p>Cost: $5; $<em>x_i</em>$</p>'}}, ...
            'literal', {{1, '<p>Cost: $5; $*x_i*$</p>'}}, ...
            'escaped', {{2, '<p>Cost: \$5; $*x_i*$</p>'}}, ...
            'structured', {{3, '<p>Cost: $5; <span class="math" data-math-style="inline">*x_i*</span></p>'}} )
        backtickCase = struct( ...
            'inline', {{'$`*x_i*`$', 'inline', '*x_i*', ''}}, ...
            'display', {{'$$`*x_i*`$$', 'display', '*x_i*', ''}}, ...
            'inlineDollar', {{'$`x$y`$', 'inline', 'x$y', ''}}, ...
            'displayDollars', {{'$$`x$$y`$$', 'display', 'x$$y', ''}}, ...
            'inlineDigit', {{'$`x_i`$2', 'inline', 'x_i', '2'}}, ...
            'displayDigit', {{'$$`x_i`$$2', 'display', 'x_i', '2'}}, ...
            'spaces', {{'$`  x_i  `$', 'inline', '  x_i  ', ''}}, ...
            'whitespaceOnly', {{'$`  `$', 'inline', '  ', ''}}, ...
            'emptyDisplay', {{'$$``$$', 'display', '', ''}}, ...
            'extraInlineTicks', {{'$``x`y``$', 'inline', '`x`y`', ''}}, ...
            'extraDisplayTicks', {{'$$``x`y``$$', 'display', '`x`y`', ''}}, ...
            'unequalTicks', {{'$`x``$', 'inline', 'x`', ''}}, ...
            'escapedDollar', {{'$`x\$y`$', 'inline', 'x\$y', ''}} )
    end

    methods ( Test )
        function tBacktickDelimitedHtml( testCase, backtickCase, delimitedMode )
            actual = docmaker.cmarkmd2html( backtickCase{1}, delimitedMode );
            testCase.verifyEqual( actual, ['<p>' backtickCase{1} '</p>' newline()] )
        end

        function tBacktickStructuredHtml( testCase, backtickCase )
            actual = docmaker.cmarkmd2html( backtickCase{1}, 3 );
            expected = sprintf( ...
                '<p><span class="math" data-math-style="%s">%s</span>%s</p>\n', ...
                backtickCase{2}, backtickCase{3}, backtickCase{4} );
            testCase.verifyEqual( actual, expected )
        end

        function tBacktickOffKeepsMarkdownCode( testCase )
            actual = docmaker.cmarkmd2html( "$`*x_i*`$2", 0 );
            testCase.verifyEqual( actual, "<p>$<code>*x_i*</code>$2</p>" + newline() )
        end

        function tBacktickEmptyInlineStaysText( testCase )
            actual = docmaker.cmarkmd2html( "$``$", 3 );
            testCase.verifyEqual( actual, "<p>$``$</p>" + newline() )
        end

        function tBacktickMultilineSource( testCase, lineEnding )
            markdown = strjoin( ["$`  x_i"; "   y_j  `$"], lineEnding );
            body = "  x_i" + newline() + "   y_j  ";
            expected = "<p><span class=""math"" data-math-style=""inline"">" + ...
                body + "</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 1 ), ...
                "<p>$`" + body + "`$</p>" + newline() )
        end

        function tBacktickEscapedOpenerStaysCode( testCase )
            actual = docmaker.cmarkmd2html( "\$`x_i`$", 3 );
            testCase.verifyEqual( actual, ...
                "<p>$<code>x_i</code>$</p>" + newline() )
        end

        function tBacktickMissingCloserFallsBack( testCase )
            actual = docmaker.cmarkmd2html( "$`*x_i*", 3 );
            testCase.verifyEqual( actual, ...
                "<p>$`<em>x_i</em></p>" + newline() )
        end

        function tBacktickDoesNotCrossBlankLine( testCase )
            markdown = "$`x_i" + newline() + newline() + "y_j`$";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), ...
                docmaker.cmarkmd2html( markdown, 0 ) )
        end

        function tBacktickMixedMath( testCase )
            markdown = "$x_i$ $`y$z`$2 $$`a$b`$$ $w$";
            expected = "<p><span class=""math"" data-math-style=""inline"">x_i</span> " + ...
                "<span class=""math"" data-math-style=""inline"">y$z</span>2 " + ...
                "<span class=""math"" data-math-style=""display"">a$b</span> " + ...
                "<span class=""math"" data-math-style=""inline"">w</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tBacktickInternalTicksStaySource( testCase )
            actual = docmaker.cmarkmd2html( "$x`y`z$", 3 );
            testCase.verifyEqual( actual, ...
                "<p><span class=""math"" data-math-style=""inline"">x`y`z</span></p>" + newline() )
        end

        function tBacktickHtmlEscaping( testCase )
            markdown = "$`x < y &amp; z`$";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 1 ), ...
                "<p>$`x &lt; y &amp;amp; z`$</p>" + newline() )
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), ...
                "<p><span class=""math"" data-math-style=""inline"">" + ...
                "x &lt; y &amp;amp; z</span></p>" + newline() )
        end

        function tBacktickLinkAndTableSource( testCase )
            markdown = strjoin( ["[label $`x$y`$](https://example.com/)"; ""; ...
                "| A |"; "| - |"; "| $`a\|b$c`$ |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, 3 );
            testCase.verifyTrue( contains( actual, ...
                "<a href=""https://example.com/"">label " + ...
                "<span class=""math"" data-math-style=""inline"">x$y</span></a>" ) )
            testCase.verifyTrue( contains( actual, ...
                "<td><span class=""math"" data-math-style=""inline"">a\|b$c</span></td>" ) )
        end

        function tBacktickContainers( testCase )
            markdown = strjoin( ["> $`x$y`$"; ""; "- $$`a$b`$$"], newline() );
            actual = docmaker.cmarkmd2html( markdown, 3 );
            testCase.verifyTrue( contains( actual, "<blockquote>" ) )
            testCase.verifyTrue( contains( actual, "<ul>" ) )
            testCase.verifyTrue( contains( actual, ...
                "<span class=""math"" data-math-style=""inline"">x$y</span>" ) )
            testCase.verifyTrue( contains( actual, ...
                "<span class=""math"" data-math-style=""display"">a$b</span>" ) )
        end

        function tBacktickCodeAndImagesStayText( testCase )
            markdown = strjoin( ["``$`x_i`$`` ![formula $`y_j`$](image.png)"; ...
                ""; "```text"; "$`a$b`$"; "```"], newline() );
            expected = "<p><code>$`x_i`$</code> " + ...
                "<img src=""image.png"" alt=""formula $`y_j`$"" /></p>" + newline() + ...
                "<pre><code class=""language-text"">$`a$b`$" + newline() + ...
                "</code></pre>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tInlineHtml( testCase, inlineCase )
            actual = docmaker.cmarkmd2html( inlineCase{1}, true );
            testCase.verifyEqual( actual, [inlineCase{2} newline()] )
        end

        function tInvalidFlag( testCase, invalidFlag )
            testCase.verifyError( ...
                @() docmaker.cmarkmd2html( "$x$", invalidFlag ), ...
                "docmaker:InvalidValue" )
        end

        function tNumericLiteralModes( testCase, literalMode )
            actual = docmaker.cmarkmd2html( "\$5 and $*x*$", literalMode );
            testCase.verifyEqual( actual, "<p>$5 and $*x*$</p>" + newline() )
        end

        function tFourMathOutputs( testCase, outputCase )
            actual = docmaker.cmarkmd2html( "Cost: \$5; $*x_i*$", outputCase{1} );
            testCase.verifyEqual( actual, string(outputCase{2}) + newline() )
        end

        function tEscapedNumericModes( testCase, escapedNumericMode )
            actual = docmaker.cmarkmd2html( "\$5 and $*x*$", escapedNumericMode );
            testCase.verifyEqual( actual, "<p>\$5 and $*x*$</p>" + newline() )
        end

        function tEscapedModeKeepsFormulaAndCodeSource( testCase )
            markdown = "\$5 $2+\$2$ $`\text{$5}`$ `\$code\$`";
            expected = "<p>\$5 $2+\$2$ $`\text{$5}`$ " + ...
                "<code>\$code\$</code></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 2 ), expected )
        end

        function tEscapedModeCodeBlocksStayCode( testCase )
            markdown = strjoin( ["```text"; "\$code\$"; "```"; ""; ...
                "    \$indented\$"], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 2 ), ...
                docmaker.cmarkmd2html( markdown, 0 ) )
        end

        function tEscapedModeFallbackAndTableSource( testCase )
            markdown = strjoin( ["$$"; "# Heading \$5"; ...
                "| A | B |"; "| - | - |"; "| \$5 | $`a\|b$c`$ |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, 2 );
            testCase.verifyTrue( contains( actual, "<h1>Heading \$5</h1>" ) )
            testCase.verifyTrue( contains( actual, "<td>\$5</td>" ) )
            testCase.verifyTrue( contains( actual, "<td>$`a\|b$c`$</td>" ) )
        end

        function tNumericOffMode( testCase )
            testCase.verifyEqual( docmaker.cmarkmd2html( "$*x*$", 0 ), ...
                docmaker.cmarkmd2html( "$*x*$", false ) )
        end

        function tStructuredHtml( testCase, structuredCase )
            actual = docmaker.cmarkmd2html( structuredCase{1}, 3 );
            expected = sprintf( ...
                '<p><span class="math" data-math-style="%s">%s</span></p>\n', ...
                structuredCase{2}, structuredCase{3} );
            testCase.verifyEqual( actual, expected )
        end

        function tStructuredScalarStringAndCharacterTypes( testCase )
            testCase.verifyClass( docmaker.cmarkmd2html( "$x$", 3 ), "string" )
            testCase.verifyClass( docmaker.cmarkmd2html( '$x$', uint8(3) ), "char" )
            testCase.verifyEqual( docmaker.cmarkmd2html( "", 3 ), "" )
        end

        function tFourStateRuntimeSwitching( testCase )
            markdown = "\$5 and $*x*$";
            structured = docmaker.cmarkmd2html( markdown, 3 );
            off = docmaker.cmarkmd2html( markdown, 0 );
            literal = docmaker.cmarkmd2html( markdown, 1 );
            escaped = docmaker.cmarkmd2html( markdown, 2 );
            repeated = docmaker.cmarkmd2html( markdown, 3 );
            testCase.verifyEqual( structured, ...
                "<p>$5 and <span class=""math"" data-math-style=""inline"">*x*</span></p>" + newline() )
            testCase.verifyEqual( escaped, "<p>\$5 and $*x*$</p>" + newline() )
            testCase.verifyEqual( off, docmaker.cmarkmd2html( markdown ) )
            testCase.verifyEqual( literal, docmaker.cmarkmd2html( markdown, true ) )
            testCase.verifyEqual( repeated, structured )
        end

        function tStructuredDedicatedBlockWhitespace( testCase, lineEnding )
            markdown = strjoin( ["  $$  "; "  # x_i  "; "  $$  "], lineEnding );
            body = "  " + newline() + "  # x_i  " + newline() + "  ";
            expected = "<p><span class=""math"" data-math-style=""display"">" + ...
                body + "</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tStructuredMathFence( testCase, fence )
            markdown = strjoin( [fence + "math"; "a_i"; ""; "*b_j*"; fence], newline() );
            body = "a_i" + newline() + newline() + "*b_j*" + newline();
            expected = "<p><span class=""math"" data-math-style=""display"">" + ...
                body + "</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tStructuredEmptyMathFence( testCase )
            markdown = "```math" + newline() + "```";
            expected = "<p><span class=""math"" data-math-style=""display""></span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tStructuredMultilineInline( testCase )
            body = "x_i +" + newline() + "  y_j";
            markdown = "$" + body + "$";
            expected = "<p><span class=""math"" data-math-style=""inline"">" + ...
                body + "</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tStructuredMixedMathAndEscapedProse( testCase )
            markdown = "\$literal\$ $x_i$ and $$y_j$$";
            expected = "<p>$literal$" + ...
                " <span class=""math"" data-math-style=""inline"">x_i</span>" + ...
                " and <span class=""math"" data-math-style=""display"">y_j</span></p>" + newline();
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), expected )
        end

        function tStructuredCodeAndImageAttributesStayText( testCase )
            markdown = "`$*x*$` ![formula $x_i$](image.png)";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), ...
                docmaker.cmarkmd2html( markdown, 1 ) )
        end

        function tStructuredRejectsInvalidMath( testCase )
            markdown = "$ *x*$ and $20,000 and $30,000";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, 3 ), ...
                docmaker.cmarkmd2html( markdown, 0 ) )
        end

        function tStructuredFallbackAndTableSource( testCase )
            markdown = strjoin( ["$$"; "# Heading"; "[ref]: https://example.com/"; ...
                "# Table"; "| A | B |"; "| - | - |"; ...
                "| $a\|b$ | [label][ref] |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, 3 );
            testCase.verifyTrue( contains( actual, ...
                "<td><span class=""math"" data-math-style=""inline"">a\|b</span></td>" ) )
            testCase.verifyTrue( contains( actual, ...
                "<a href=""https://example.com/"">label</a>" ) )
            testCase.verifyTrue( contains( actual, "<p>$$</p>" ) )
        end

        function tRuntimeSwitching( testCase )
            markdown = "$*x*$";
            first = docmaker.cmarkmd2html( markdown, true );
            disabled = docmaker.cmarkmd2html( markdown, false );
            legacy = docmaker.cmarkmd2html( markdown );
            second = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyEqual( first, "<p>$*x*$</p>" + newline() )
            testCase.verifyEqual( disabled, "<p>$<em>x</em>$</p>" + newline() )
            testCase.verifyEqual( disabled, legacy )
            testCase.verifyEqual( second, first )
        end

        function tScalarStringAndCharacterTypes( testCase )
            testCase.verifyClass( docmaker.cmarkmd2html( "$x$", true ), "string" )
            testCase.verifyClass( docmaker.cmarkmd2html( '$x$', true ), "char" )
            testCase.verifyEqual( docmaker.cmarkmd2html( "", true ), "" )
        end

        function tDedicatedBlockProtectsMarkdown( testCase, lineEnding )
            markdown = strjoin( ["$$"; "# heading"; "- *x_i*"; "$$"], ...
                lineEnding );
            actual = docmaker.cmarkmd2html( markdown, true );
            expected = strjoin( ["<p>$$"; "# heading"; "- *x_i*"; ...
                "$$</p>"; ""], newline() );
            testCase.verifyEqual( actual, expected )
        end

        function tDedicatedBlockPreservesIndentation( testCase )
            markdown = strjoin( ["  $$  "; "  x_i + y_j  "; "  $$  "], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            expected = "<p>" + markdown + "</p>" + newline();
            testCase.verifyEqual( actual, expected )
        end

        function tDedicatedBlockInterruptsProse( testCase )
            markdown = strjoin( ["Before *math*"; "$$"; "# x_i"; "$$"], newline() );
            expected = strjoin( ["<p>Before <em>math</em></p>"; ...
                "<p>$$"; "# x_i"; "$$</p>"; ""], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), expected )
        end

        function tInlineContinuationWhitespace( testCase )
            markdown = strjoin( ["Before $x_i +"; "  y_j +"; " z_k$ after"], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                "<p>" + markdown + "</p>" + newline() )
        end

        function tOrdinaryContinuationWhitespace( testCase )
            markdown = "Before $5" + newline() + "  *after*";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                docmaker.cmarkmd2html( markdown, false ) )
        end

        function tMultipleExpressionsRetainContinuationWhitespace( testCase )
            markdown = strjoin( ["$x_i$ and $y_j +"; "  z_k$ and $$a_i +"; ...
                " b_j$$ and $c_k$"], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                "<p>" + markdown + "</p>" + newline() )
        end

        function tMathSourceSurvivesInvalidFollowingBlock( testCase )
            markdown = strjoin( ["$x_i +"; "  y_j$"; "$$"; "unclosed"], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                "<p>" + markdown + "</p>" + newline() )
        end

        function tTableMathPreservesEscapedPipes( testCase )
            markdown = strjoin( ["| $h\|k$ | B |"; "| - | - |"; ...
                "| first | second |"; "| $a\|b$ and $c\|d$ | text |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyTrue( contains( actual, "<th>$h\|k$</th>" ) )
            testCase.verifyTrue( contains( actual, "<td>$a\|b$ and $c\|d$</td>" ) )
        end

        function tTableMathPreservesEscapedPipesInSecondCell( testCase )
            markdown = strjoin( ["| A | B |"; "| - | - |"; ...
                "| text | $a\|b$ |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyTrue( contains( actual, "<td>$a\|b$</td>" ) )
        end

        function tFallbackReferenceRefreshKeepsTableSource( testCase )
            markdown = strjoin( ["Before"; ""; "$$"; "# Heading"; ...
                "[ref]: https://example.com/"; "# Table"; "| A | B |"; "| - | - |"; ...
                "| $a\|b$ | [label][ref] |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyTrue( contains( actual, "<td>$a\|b$</td>" ) )
            testCase.verifyTrue( contains( actual, ...
                "<a href=""https://example.com/"">label</a>" ) )
        end

        function tUnicodeWhitespaceAfterOpener( testCase )
            markdown = "$" + string( char(160) ) + "*x*$";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                docmaker.cmarkmd2html( markdown, false ) )
        end

        function tUnicodeWhitespaceBeforeCloser( testCase )
            markdown = "$*x*" + string( char(8195) ) + "$";
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                docmaker.cmarkmd2html( markdown, false ) )
        end

        function tMathFenceRequiresWholeInfoWord( testCase )
            markdown = strjoin( ["```mathematics"; "$*x*$"; "```"], newline() );
            testCase.verifyEqual( docmaker.cmarkmd2html( markdown, true ), ...
                docmaker.cmarkmd2html( markdown, false ) )
        end

        function tUnclosedBlockFallsBack( testCase )
            markdown = strjoin( ["$$"; "# Heading"; "- *item*"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tBlankLineFallsBack( testCase )
            markdown = strjoin( ["$$"; "*x*"; ""; "# Heading"; "$$"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tEmptyBlockFallsBack( testCase )
            markdown = "$$" + newline() + "$$";
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tFallbackResolvesExternalReference( testCase )
            markdown = strjoin( ["$$"; "[label][ref]"; ""; ...
                "[ref]: https://example.com/path?a=1&b=2"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tFallbackDefinesReferenceForOutsideLinks( testCase )
            markdown = strjoin( ["[label][ref]"; ""; "$$"; ...
                "# Heading"; "[ref]: https://example.com/"; ""; ...
                "[label][ref]"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tFallbackKeepsFirstReferenceDefinition( testCase )
            markdown = strjoin( ["$$"; "# Heading"; ...
                "[ref]: https://example.com/first"; ""; ...
                "[ref]: https://example.com/second"; ""; "[label][ref]"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tFallbackPreservesPrecedingParagraph( testCase )
            markdown = strjoin( ["Before *math*"; "$$"; "x_i"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tEmptyBlockPreservesFollowingParagraph( testCase )
            markdown = strjoin( ["$$"; "$$"; "After *math*"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tFallbackKeepsTableAndEmojiExtensions( testCase )
            markdown = strjoin( ["$$"; "| A | B |"; "| - | - |"; ...
                "| :smile: | $*x*$ |"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyTrue( contains( actual, "<table>" ) )
            testCase.verifyTrue( contains( actual, "$*x*$" ) )
            testCase.verifyFalse( contains( actual, ":smile:" ) )
        end

        function tUtf8Source( testCase )
            markdown = "$α_i + β_j$";
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyEqual( actual, "<p>" + markdown + "</p>" + newline() )
        end

        function tDollarEscapeParity( testCase )
            actual = docmaker.cmarkmd2html( "\\$*x*$ and \\\$5", true );
            testCase.verifyTrue( contains( actual, "\$*x*$" ) )
            testCase.verifyTrue( contains( actual, "\$5" ) )
            testCase.verifyFalse( contains( actual, "<em>" ) )
        end

        function tMathFence( testCase, fence )
            markdown = strjoin( [fence + "math"; "a_i"; ""; "*b_j*"; ...
                fence + extractBefore( fence, 2 )], newline() );
            expected = strjoin( ["<p>$$"; "a_i"; ""; "*b_j*"; ...
                "$$</p>"; ""], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyEqual( actual, expected )
        end

        function tUnclosedMathFence( testCase )
            markdown = "```math" + newline() + "x_i";
            actual = docmaker.cmarkmd2html( markdown, true );
            expected = strjoin( ["<p>$$"; "x_i"; "$$</p>"; ""], newline() );
            testCase.verifyEqual( actual, expected )
        end

        function tOrdinaryFenceStaysCode( testCase )
            markdown = strjoin( ["````text"; "```math"; "$*x*$"; "````"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tIndentedCodeStaysCode( testCase )
            markdown = "    $*x*$";
            actual = docmaker.cmarkmd2html( markdown, true );
            ordinary = docmaker.cmarkmd2html( markdown, false );
            testCase.verifyEqual( actual, ordinary )
        end

        function tContainerBlocks( testCase )
            markdown = strjoin( ["> $$"; "> *x_i*"; "> $$"; ""; ...
                "- ```math"; "  y_j"; "  ```"], newline() );
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyTrue( contains( actual, "<blockquote>" ) )
            testCase.verifyTrue( contains( actual, "<ul>" ) )
            testCase.verifyTrue( contains( actual, "$$" + newline() + "*x_i*" ) )
            testCase.verifyTrue( contains( actual, "$$" + newline() + "y_j" ) )
            testCase.verifyFalse( contains( actual, "<code" ) )
        end

        function tMultilineInline( testCase )
            markdown = "$x_i +" + newline() + " y_j$";
            actual = docmaker.cmarkmd2html( markdown, true );
            testCase.verifyEqual( actual, "<p>" + markdown + "</p>" + newline() )
        end

        function tLiteralProseDollars( testCase )
            actual = docmaker.cmarkmd2html( "\$not math\$", true );
            testCase.verifyEqual( actual, "<p>$not math$</p>" + newline() )
        end

        function tEscapedProseDollars( testCase )
            actual = docmaker.cmarkmd2html( "\$not math\$", 2 );
            testCase.verifyEqual( actual, "<p>\$not math\$</p>" + newline() )
        end

        function tNativeLiteralSourceInXml( testCase )
            markdown = "$\dot{m}_{th} + *x*$";
            doc = docmaker.md2xml( markdown, "MathMode", "plain" );
            root = doc.getDocumentElement();
            testCase.verifyTrue( contains( string( root.TextContent ), markdown ) )
            testCase.verifyEqual( root.getElementsByTagName( "em" ).getLength(), 0 )
        end

        function tNativeStructuredSourceInXml( testCase )
            doc = docmaker.md2xml( "$\dot{m}_{th} + *x*$", "MathMode", "typeset" );
            span = doc.getElementsByTagName( "span" ).item( 0 );
            testCase.verifyEqual( string( span.TextContent ), "\dot{m}_{th} + *x*" )
            testCase.verifyEqual( string( span.getAttribute( "class" ) ), "math" )
            testCase.verifyEqual( doc.getElementsByTagName( "em" ).getLength(), 0 )
        end

        function tPlainEscapedDollars( testCase )
            doc = docmaker.md2xml( "\$literal\$ and $2+\$2$", "MathMode", "plain" );
            text = string( doc.getDocumentElement().TextContent );
            testCase.verifyTrue( contains( text, "$literal$ and $2+\$2$" ) )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).getLength(), 0 )
        end

        function tTypesetEscapedDollars( testCase )
            doc = docmaker.md2xml( "\$literal\$ and $2+\$2$", "MathMode", "typeset" );
            text = string( doc.getDocumentElement().TextContent );
            testCase.verifyEqual( text, "$literal$ and 2+\$2" )
            testCase.verifyEqual( doc.getElementsByTagName( "span" ).getLength(), 1 )
        end

        function tOffUsesOrdinaryMarkdown( testCase )
            doc = docmaker.md2xml( "$*x*$ and \$literal\$", "MathMode", "off" );
            testCase.verifyEqual( doc.getElementsByTagName( "em" ).getLength(), 1 )
            testCase.verifyTrue( contains( string( doc.getDocumentElement().TextContent ), ...
                "$x$ and $literal$" ) )
        end
    end
end
