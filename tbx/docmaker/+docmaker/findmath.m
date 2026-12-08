function [startPos, endPos, mathType] = findmath( md )
%docmaker.findmath  Find dollar-delimited math in Markdown
%
%   [startPos,endPos,mathType] = docmaker.findmath(md) returns the source
%   positions and types of recognized mathematical expressions in md.
%   startPos and endPos are column vectors of 1-based inclusive indices
%   into char(md), including the dollar delimiters. Ranges are ordered
%   and do not overlap. mathType is a string column vector containing
%   "inline" or "display" for each corresponding expression.
%
%   The recognizer handles inline $...$ and display $$...$$ math using
%   Pandoc's tex_math_dollars delimiter rules, as recorded in math.md.
%   Expressions can wrap across nonblank lines. Blank lines and fenced
%   or indented code blocks terminate expressions. Inline code is excluded.
%   Code blocks within lists and blockquotes, link destinations, and raw
%   HTML are not fully parsed. Backtick math is not recognized.
%
%   If md contains no recognized math, startPos and endPos are 0-by-1
%   double vectors and mathType is a 0-by-1 string vector.
%
%   See also docmaker.githubpre, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

source = char( md );
[blockMask, codeMask] = markdownCodeMasks( source );
ranges = findMathRanges( source, blockMask, codeMask );

startPos = ranges(:, 1);
endPos = ranges(:, 2);
types = ["inline"; "display"];
mathType = types(ranges(:, 3));

end % findmath

function [blockMask, codeMask] = markdownCodeMasks( source )
%markdownCodeMasks  Mark code blocks separately from all code in Markdown
%
%   [blockMask,codeMask] = markdownCodeMasks(source) returns logical row
%   vectors with one element per character in the character vector source.
%   blockMask marks fenced and indented code blocks. codeMask also marks
%   inline code spans. Both masks include the code delimiters.
%
%   The first pass examines lines, tracking open fences and indented code.
%   Fences close with the same character and at least the opening run
%   length. Indented code starts with four or more columns after a blank
%   line or at the beginning of source. Entire block lines, including line
%   endings, are marked. List and blockquote containers are not parsed.
%
%   The second pass copies blockMask to codeMask and searches outside
%   blocks for unescaped backtick openers. A span closes at a backtick run
%   of the same length; backslashes inside the span are literal. Searches
%   stop at blank lines or code blocks. Matched spans are marked, then
%   scanning resumes after the closer. Unmatched backticks remain unmarked.

n = numel( source );
blockMask = false( 1, n );
codeMask = false( 1, n );
if n == 0
    return
end

newlinePositions = find( source == newline );
lineStarts = [1, newlinePositions + 1];
lineFullEnds = [newlinePositions, n];
if lineStarts(end) > n
    lineStarts(end) = [];
    lineFullEnds(end) = [];
end

inFence = false;
fenceCharacter = char( 0 );
fenceLength = 0;
inIndentedCode = false;
previousLineBlank = true;

for ii = 1:numel( lineStarts )
    first = lineStarts(ii);
    fullLast = lineFullEnds(ii);
    last = fullLast;
    if source(last) == newline
        last = last - 1;
    end
    if last >= first && source(last) == char( 13 )
        last = last - 1;
    end

    [blankLine, indent] = lineIndent( source, first, last );
    wasBlank = previousLineBlank;
    previousLineBlank = blankLine;

    if inFence
        blockMask(first:fullLast) = true;
        if isFenceClose( source, first, last, ...
                fenceCharacter, fenceLength )
            inFence = false;
        end
        continue
    end

    [opensFence, marker, markerLength] = ...
        isFenceOpen( source, first, last );
    if opensFence
        blockMask(first:fullLast) = true;
        inFence = true;
        fenceCharacter = marker;
        fenceLength = markerLength;
        continue
    end

    if inIndentedCode
        if blankLine || indent >= 4
            blockMask(first:fullLast) = true;
            continue
        end
        inIndentedCode = false;
    elseif indent >= 4 && wasBlank
        blockMask(first:fullLast) = true;
        inIndentedCode = true;
        continue
    end
end

% Mark inline code spans delimited by backtick runs of equal length.
codeMask = blockMask;
ii = 1;
while ii <= n
    if source(ii) ~= '`' || codeMask(ii) || isescaped( source, ii )
        ii = ii + 1;
        continue
    end

    openingLength = repetitions( source, ii );
    closingStart = 0;
    jj = ii + openingLength;
    while jj <= n
        % A code span cannot continue into another paragraph or code block.
        if blockMask(jj) || isBlankLineBreak( source, jj )
            break
        end
        % Backslashes are literal inside code, including before a closer.
        if source(jj) == '`'
            runLength = repetitions( source, jj );
            if runLength == openingLength
                closingStart = jj;
                break
            end
            jj = jj + runLength;
        else
            jj = jj + 1;
        end
    end

    if closingStart > 0
        closingEnd = closingStart + openingLength - 1;
        codeMask(ii:closingEnd) = true;
        ii = closingEnd + 1;
    else
        ii = ii + openingLength;
    end
end

end % markdownCodeMasks

function [blankLine, indent] = lineIndent( source, first, last )
%lineIndent  Return whether a line is blank and its leading indentation
%
%   [blankLine,indent] = lineIndent(source,first,last) examines a line in
%   the character vector source. first and last are inclusive indices of
%   its contents, excluding the line ending. last < first denotes an empty
%   line. blankLine indicates an empty or whitespace-only line, and indent
%   is the number of leading columns occupied by spaces and tabs.
%
%   Scan from first until the first character that is neither a space nor
%   a tab. Spaces add one column; tabs advance to four-column stops.
%   The line is blank if the scan passes last.

indent = 0;
ii = first;
while ii <= last && (source(ii) == ' ' || source(ii) == char( 9 ))
    if source(ii) == char( 9 )
        % Tabs advance to the next four-column indentation stop.
        indent = indent + 4 - mod( indent, 4 );
    else
        indent = indent + 1;
    end
    ii = ii + 1;
end
blankLine = ii > last;

end % lineIndent

function [tf, marker, runLength] = isFenceOpen( source, first, last )
%isFenceOpen  Detect a CommonMark fenced-code opener
%
%   [tf,marker,runLength] = isFenceOpen(source,first,last) examines the
%   inclusive line-content indices first:last in the character vector
%   source, excluding the line ending. tf indicates a valid opening fence.
%   marker and runLength describe the candidate backtick or tilde run, or
%   are char(0) and 0 if no candidate run is found.
%
%   Skip up to three leading spaces and count the following backticks or
%   tildes. A fence needs at least three matching characters. For backtick
%   fences, the remaining text must contain no backticks; tilde fences have
%   no corresponding restriction on the remaining text.

tf = false;
marker = char( 0 );
runLength = 0;
ii = first;
while ii <= last && source(ii) == ' ' && ii - first < 3
    ii = ii + 1;
end
if ii <= last && (source(ii) == '`' || source(ii) == '~')
    marker = source(ii);
    runLength = repetitions( source, ii );
    if runLength >= 3
        rest = source(ii + runLength:last);
        tf = marker ~= '`' || ~any( rest == '`' );
    end
end

end % isFenceOpen

function tf = isFenceClose( source, first, last, marker, fenceLength )
%isFenceClose  Detect a matching CommonMark fenced-code closer
%
%   tf = isFenceClose(source,first,last,marker,fenceLength) examines the
%   inclusive line-content indices first:last in the character vector
%   source, excluding the line ending. marker is the opening fence's
%   backtick or tilde character, and fenceLength is its run length.
%
%   Skip up to three leading spaces, then require a run of marker with at
%   least fenceLength characters. The remainder of the line must contain
%   only spaces or tabs. Return false if any of these checks fails.

tf = false;
ii = first;
while ii <= last && source(ii) == ' ' && ii - first < 3
    ii = ii + 1;
end
if ii > last || source(ii) ~= marker
    return
end

runLength = repetitions( source, ii );
if runLength < fenceLength
    return
end

rest = source(ii + runLength:last);
tf = all( rest == ' ' | rest == char( 9 ) );

end % isFenceClose

function ranges = findMathRanges( source, blockMask, codeMask )
%findMathRanges  Locate dollar-delimited equations outside code
%
%   ranges = findMathRanges(source,blockMask,codeMask) scans the character
%   vector source. The logical masks have one element per character:
%   blockMask marks code blocks, and codeMask marks blocks and inline code.
%   Each row of ranges contains inclusive start and end indices, followed
%   by the delimiter width: 1 for inline math or 2 for display math. With
%   no matches, ranges is a 0-by-3 double array.
%
%   Scan from left to right for unescaped dollars outside code. Consider
%   only complete runs of one or two dollars. An inline opener must be
%   followed immediately by a nonspace character; display openers allow
%   whitespace. Search for a valid closer without crossing a blank line
%   or code block.
%   On success, record the original indices and resume after the closer,
%   ensuring ordered, nonoverlapping ranges. On failure, resume after the
%   rejected opener so later dollars can be reconsidered as openers.

ranges = zeros( 0, 3 );
n = numel( source );
ii = 1;
while ii <= n
    if source(ii) ~= '$' || codeMask(ii) || isescaped( source, ii )
        ii = ii + 1;
        continue
    end

    width = repetitions( source, ii );
    % Only single and double dollar delimiters are supported.
    if width > 2 || (ii > 1 && source(ii-1) == '$')
        ii = ii + width;
        continue
    end

    afterOpen = ii + width;
    if afterOpen > n
        ii = afterOpen;
        continue
    end
    if width == 1 && isspace( source(afterOpen) )
        ii = afterOpen;
        continue
    end

    closingStart = findClosingDollar( source, blockMask, codeMask, ...
        afterOpen, width );
    if closingStart == 0
        ii = afterOpen;
        continue
    end

    ranges(end+1, :) = [ii, closingStart + width - 1, width]; %#ok<AGROW>
    ii = closingStart + width;
end

end % findMathRanges

function closingStart = findClosingDollar( source, blockMask, ...
    codeMask, start, width )
%findClosingDollar  Find a matching unescaped dollar delimiter
%
%   closingStart = findClosingDollar(source,blockMask,codeMask,start,width)
%   searches the character vector source from index start, immediately
%   after an opening delimiter. width is 1 for inline math or 2 for display
%   math. The logical masks index source, marking code blocks in blockMask
%   and all code in codeMask. Return the closer's first index, or 0 if the
%   opening delimiter has no valid closer.
%
%   Search forward, skipping escaped dollars and dollars inside code.
%   Stop at a blank line, code block, or the end of source. At the first
%   matching dollar run, require nonblank content. Inline closers must also
%   follow a nonspace character and must not precede a digit. Accept this
%   closer or return 0 immediately, allowing the outer scan to reconsider
%   a rejected closer as an opener for a later expression.

closingStart = 0;
n = numel( source );
ii = start;
while ii <= n
    % Code blocks end the surrounding prose; do not search beyond them.
    if blockMask(ii) || isBlankLineBreak( source, ii )
        return
    end
    if source(ii) ~= '$' || codeMask(ii) || isescaped( source, ii )
        ii = ii + 1;
        continue
    end

    runLength = repetitions( source, ii );
    if runLength == width
        beforeClose = ii - 1;
        afterClose = ii + width;
        hasContent = any( ~isspace( source(start:beforeClose) ) );
        hasValidLeftBoundary = width == 2 || ...
            (beforeClose >= start && ~isspace( source(beforeClose) ));
        hasValidRightBoundary = width == 2 || afterClose > n || ...
            ~isstrprop( source(afterClose), 'digit' );
        if hasContent && hasValidLeftBoundary && hasValidRightBoundary
            closingStart = ii;
        end
        % A rejected closer may open a later equation. Reject this opener
        % so the outer scan can reconsider that dollar instead of spanning it.
        return
    end
    ii = ii + runLength;
end

end % findClosingDollar

function tf = isBlankLineBreak( c, i )
%isBlankLineBreak  Detect a blank line after a line feed
%
%   tf = isBlankLineBreak(c,i) checks 1-based index i in the character
%   vector c. Return true when c(i) is a line feed followed only by
%   whitespace and another line feed.
%
%   Find the next line feed after i and check that every character from i
%   through that line feed is whitespace. This recognizes empty or
%   whitespace-only lines with LF or CRLF endings. Return false if c(i) is
%   not a line feed or no following line feed is found.

tf = false;
if c(i) ~= 10
    return
end
j = i + find( c(i+1:end) == 10, 1, 'first' );
tf = ~isempty( j ) && all( isspace( c(i:j) ) );

end % isBlankLineBreak

function tf = isescaped( c, i )
%isescaped  Test whether a character has an odd backslash prefix
%
%   tf = isescaped(c,i) checks whether the character at position i of the
%   vector c is escaped, i.e., immediately preceded by an odd number of
%   backslashes.

j = find( c(1:i-1) ~= '\', 1, 'last' ); % last non-backslash
if isempty( j ), j = 0; end % only backslashes
tf = mod( i - j - 1, 2 ) == 1; % odd number of backslashes

end % isescaped

function n = repetitions( c, i )
%repetitions  Count a run of repeated characters
%
%   n = repetitions(c,i) counts consecutive repetitions of c(i) in
%   the character vector c, starting at character index i.

n = find( c(i:end) ~= c(i), 1, "first" ) - 1; % first non-match
if isempty( n ), n = strlength( c ) - i + 1; end % the rest

end % repetitions
