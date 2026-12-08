function [startPos, endPos, mathType, contentPos] = findmath( md )
%docmaker.findmath  Find mathematical expressions in Markdown
%
%   [startPos,endPos,mathType] = docmaker.findmath(md) returns the source
%   positions and types of recognized mathematical expressions in md.
%   startPos and endPos are column vectors of 1-based inclusive indices
%   into char(md), including dollar, backtick, or fence delimiters.
%   Ranges are ordered and do not overlap. mathType is a string column
%   vector containing "inline" or "display" for each expression.
%
%   [startPos,endPos,mathType,contentPos] = docmaker.findmath(md) also
%   returns a cell column vector of source indices for each formula's
%   contents. These exclude delimiters, container prefixes, and fence
%   indentation. Select char(md) at these indices to extract the formula.
%   Normalize CR to LF; a nonempty fenced formula may need a final LF when
%   its source ends without one. Empty formulas have empty index vectors.
%
%   The recognizer follows native cmark math: $...$, $$...$$,
%   dollar-backtick math, dedicated $$ blocks, and fences whose first info
%   word is "math".
%   Ordinary inline dollar boundaries exclude whitespace and a following
%   ASCII digit. Backtick math protects interior dollars and relaxes these
%   boundaries. LF, CRLF, and CR retain their original source indices.
%
%   Paragraphs, headings, lists, blockquotes, and table cells provide the
%   context. Ordinary code, link destinations, image descriptions,
%   reference definitions, autolinks, and HTML blocks are excluded. Math
%   in link labels and ordinary inline HTML is allowed.
%
%   With no matches, startPos and endPos are 0-by-1 double vectors and
%   mathType is a 0-by-1 string vector. Source text is not replaced, and
%   the cmark MEX is not required.
%
%   See also docmaker.githubpre, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

source = char( md );
[chunks, ranges, references, contentPos] = markdownBlocks( source );
for ii = 1:numel( chunks )
    chunk = chunks{ii};
    [inlineRanges, inlineContents] = inlineMath( ...
        chunk.text, chunk.positions, references );
    ranges = [ranges; inlineRanges]; %#ok<AGROW>
    contentPos = [contentPos; inlineContents]; %#ok<AGROW>
end
[ranges, order] = sortrows( ranges, 1 );
contentPos = contentPos(order);
startPos = ranges(:, 1);
endPos = ranges(:, 2);
types = ["inline"; "display"];
mathType = types(ranges(:, 3));

end % findmath

function [chunks, ranges, references, contents] = markdownBlocks( source )
%markdownBlocks  Separate inline contexts and recognize display blocks
%
%   chunks = markdownBlocks(source) separates the complete Markdown
%   character row vector source into inline contexts. Each cell contains
%   a struct with text (a character row vector with LF line endings) and
%   positions (matching 1-based character indices in source). Container
%   prefixes and excluded Markdown blocks are omitted.
%
%   [chunks,ranges] = markdownBlocks(...) also returns display-block ranges
%   as rows [startPos,endPos,type], using inclusive source indices and type
%   2 for display math. Inline math is recognized separately.
%
%   [chunks,ranges,references] = markdownBlocks(...) also returns a string
%   column vector of normalized reference labels for link recognition.
%
%   [chunks,ranges,references,contents] = markdownBlocks(...) also returns
%   a cell column vector of formula content indices, one cell per range.
%   These exclude delimiters, container prefixes, and fence indentation.

chunks = {};
ranges = zeros( 0, 3 );
references = strings( 0, 1 );
contents = cell( 0, 1 );
if isempty( source )
    return
end
[endingStarts, endingEnds] = regexp( source, '\r\n|\r|\n' );
starts = [1, endingEnds + 1];
ends = [endingStarts - 1, numel( source )];
% Each list level records its indentation and enclosing quote depth.
levels = zeros( 0, 2 );
text = '';
positions = [];
quoteDepth = 0;
inCode = false;
inTable = false;
ii = 1;
while ii <= numel( starts )
    line = source(starts(ii):ends(ii));
    map = starts(ii):ends(ii);
    oldLevels = levels;
    [line, map, levels, newItem, depth] = containerContent( line, map, levels, true );
    [indent, ~] = indentation( line );
    blank = all( line == ' ' | line == char( 9 ) );
    if blank
        flushParagraph()
        inTable = false;
        ii = ii + 1;
        continue
    end
    [~, canStartHtml] = htmlBlockEnd( line, true );
    leftContainer = depth < quoteDepth || (~isempty( oldLevels ) && isempty( levels ));
    leftListWithQuote = depth > 0 && depth >= quoteDepth && ...
        size( levels, 1 ) < size( oldLevels, 1 );
    dollarFallback = ~isempty( regexp( text, '^ *\$\$[ \t]*$', 'once' ) );
    if newItem || depth > quoteDepth || ...
            leftListWithQuote || ...
            (leftContainer && (isempty( text ) || canStartHtml || dollarFallback))
        flushParagraph()
        inCode = false;
        inTable = false;
    end
    quoteDepth = depth;
    if indent >= 4 && (inCode || isempty( text ))
        flushParagraph()
        inCode = true;
        ii = ii + 1;
        continue
    end
    inCode = false;

    % A block owns its contents; do not parse list markers or headings in it.
    [marker, width, first, info] = fenceStart( line );
    if width > 0
        flushParagraph()
        inTable = false;
        jj = ii + 1;
        last = numel( source );
        bodyPositions = [];
        while jj <= numel( starts )
            [body, bodyMap, belongs] = blockContent( ...
                source(starts(jj):ends(jj)), starts(jj):ends(jj), levels, depth );
            if ~belongs
                last = max( map(end), starts(jj) - 1 );
                break
            end
            if fenceEnd( body, marker, width )
                last = bodyMap(end);
                jj = jj + 1;
                break
            end
            % Fenced code removes up to the opening fence's indentation.
            [~, removed] = indentation( body, first - 1 );
            bodyPositions = [bodyPositions, bodyMap(removed+1:end)]; %#ok<AGROW>
            if jj < numel( starts )
                bodyPositions(end+1) = starts(jj+1) - 1; %#ok<AGROW>
            end
            jj = jj + 1;
        end
        if ~isempty( regexp( info, '^math(?:\s|$)', 'once' ) )
            ranges(end+1, :) = [map(first), last, 2]; %#ok<AGROW>
            contents{end+1, 1} = bodyPositions; %#ok<AGROW>
        end
        ii = jj;
        continue
    end

    % Invalid dollar blocks fall back to ordinary Markdown. Blank lines
    % terminate them; unlike fences, they require a nonempty body and closer.
    first = regexp( line, '^ {0,3}\$\$[ \t]*$', 'once' );
    if ~isempty( first )
        jj = ii + 1;
        nonblank = false;
        closing = 0;
        dollar = find( line == '$', 1 );
        bodyPositions = map(dollar+2:end);
        if ii < numel( starts )
            bodyPositions(end+1) = starts(ii+1) - 1; %#ok<AGROW>
        end
        while jj <= numel( starts )
            [body, bodyMap, belongs] = blockContent( ...
                source(starts(jj):ends(jj)), starts(jj):ends(jj), levels, depth );
            if ~belongs || all( body == ' ' | body == char( 9 ) )
                break
            end
            if ~isempty( regexp( body, '^ *\$\$[ \t]*$', 'once' ) )
                closing = bodyMap(find( body == '$', 1, 'last' ));
                bodyPositions = [bodyPositions, bodyMap(1:find( body == '$', 1 )-1)]; %#ok<AGROW>
                break
            end
            bodyPositions = [bodyPositions, bodyMap]; %#ok<AGROW>
            if jj < numel( starts )
                bodyPositions(end+1) = starts(jj+1) - 1; %#ok<AGROW>
            end
            nonblank = true;
            jj = jj + 1;
        end
        if closing > 0 && nonblank
            flushParagraph()
            ranges(end+1, :) = [map(find( line == '$', 1 )), closing, 2]; %#ok<AGROW>
            contents{end+1, 1} = bodyPositions; %#ok<AGROW>
            ii = jj + 1;
            inTable = false;
            continue
        end
    end

    [htmlEnd, htmlBlock] = htmlBlockEnd( line, isempty( text ) );
    if htmlBlock
        flushParagraph()
        inTable = false;
        jj = ii;
        while jj <= numel( starts )
            if jj == ii
                body = line;
                belongs = true;
            else
                [body, ~, belongs] = blockContent( ...
                    source(starts(jj):ends(jj)), starts(jj):ends(jj), levels, depth );
            end
            if ~belongs
                break
            end
            if htmlEnd == ""
                if all( body == ' ' | body == char( 9 ) )
                    break
                end
            elseif ~isempty( regexpi( body, htmlEnd, 'once' ) )
                jj = jj + 1;
                break
            end
            jj = jj + 1;
        end
        ii = jj;
        continue
    end

    reference = regexp( line, '^ {0,3}\[((?:\\.|[^\[\]\\])+)\]:[ \t]*(\S.*)$', 'tokens', 'once' );
    if ~isempty( reference ) && isempty( text )
        destination = ['(', reference{2}, ')'];
        if destinationEnd( destination, 1 ) == numel( destination )
            references(end+1, 1) = referenceKey( reference{1} ); %#ok<AGROW>
            % A reference title may occupy the following nonblank lines.
            jj = ii + 1;
            title = '';
            titleEnd = ii;
            while jj <= numel( starts )
                body = containerContent( source(starts(jj):ends(jj)), ...
                    starts(jj):ends(jj), levels, false );
                if all( body == ' ' | body == char( 9 ) )
                    break
                end
                if isempty( title ) && isempty( regexp( body, '^\s*["''(]', 'once' ) )
                    break
                end
                title = [title, newline(), body]; %#ok<AGROW>
                candidate = ['(', reference{2}, title, ')'];
                if destinationEnd( candidate, 1 ) == numel( candidate )
                    titleEnd = jj;
                    break
                end
                jj = jj + 1;
            end
            ii = titleEnd + 1;
            continue
        end
    end

    % Table cells are independent contexts, including pipes inside code.
    heading = regexp( line, '^ {0,3}#{1,6}(?:[ \t]+|$)', 'end', 'once' );
    tableHeader = false;
    if ii < numel( starts ) && any( line == '|' ) && isempty( heading )
        [next, nextMap, belongs] = blockContent( source(starts(ii+1):ends(ii+1)), ...
            starts(ii+1):ends(ii+1), levels, depth );
        tableHeader = belongs && tableSeparator( next ) && ...
            numel( tableCells( line, map ) ) == numel( tableCells( next, nextMap ) );
    end
    if tableHeader || inTable
        flushParagraph()
        chunks = [chunks, tableCells( line, map )]; %#ok<AGROW>
        inTable = true;
        ii = ii + 1 + tableHeader;
        continue
    end

    if ~isempty( heading )
        flushParagraph()
        tail = regexp( line, '[ \t]+#+[ \t]*$', 'start', 'once' );
        if isempty( tail )
            tail = numel( line ) + 1;
        end
        chunks{end+1} = struct( 'text', line(heading+1:tail-1), ...
            'positions', map(heading+1:tail-1) ); %#ok<AGROW>
        ii = ii + 1;
        continue
    end
    if ~isempty( regexp( line, '^ {0,3}(?:=+|-+)[ \t]*$', 'once' ) ) || ...
            ~isempty( regexp( line, [ ...
                '^ {0,3}(?:\*[ \t]*){3,}$|^ {0,3}(?:_[ \t]*){3,}$|', ...
                '^ {0,3}(?:-[ \t]*){3,}$'], 'once' ) )
        flushParagraph()
        ii = ii + 1;
        continue
    end
    if ~isempty( text )
        text = [text, newline()]; %#ok<AGROW>
        positions = [positions, starts(ii)-1]; %#ok<AGROW>
    end
    text = [text, line]; %#ok<AGROW>
    positions = [positions, map]; %#ok<AGROW>
    ii = ii + 1;
end
flushParagraph()

    function flushParagraph()
        %flushParagraph  Store and clear the current inline context
        %
        %   flushParagraph() appends nonempty text and its positions map to
        %   chunks in the enclosing markdownBlocks function, then clears
        %   text and positions. It has no inputs or outputs.
        %
        %   Source indices remain paired with the normalized text.

        if ~isempty( text )
            chunks{end+1} = struct( 'text', text, 'positions', positions );
        end
        text = '';
        positions = [];
    end % flushParagraph

end % markdownBlocks

function [line, map, levels, newItem, depth] = containerContent( line, map, levels, markers )
%containerContent  Remove container prefixes and retain source maps
%
%   line = containerContent(line,map,levels,markers) removes Markdown
%   container prefixes from the character row vector line. map is a row
%   vector of original source indices, one per character. Each row of
%   levels is [indentation,quoteDepth] for an existing list level.
%   markers=true also recognizes new list items; false skips new items.
%
%   [line,map] = containerContent(...) also returns the source map with
%   entries removed wherever characters were removed from line.
%
%   [line,map,levels] = containerContent(...) also returns the updated
%   list levels, with indentation measured in columns.
%
%   [line,map,levels,newItem] = containerContent(...) also returns true
%   in newItem when a new list marker was consumed.
%
%   [line,map,levels,newItem,depth] = containerContent(...) also returns
%   the number of blockquote markers consumed.

depth = 0;
newItem = false;
% List indentation outside quotes is consumed before their quote markers.
base = 0;
if ~isempty( levels )
    indent = indentation( line );
    outer = find( levels(:, 2) == 0 & levels(:, 1) <= indent, 1, 'last' );
    if ~isempty( outer )
        base = levels(outer, 1);
        [~, last] = indentation( line, base );
        line = line(last+1:end);
        map = map(last+1:end);
    end
end
while true
    last = regexp( line, '^ {0,3}>[ \t]?', 'end', 'once' );
    if isempty( last )
        break
    end
    line = line(last+1:end);
    map = map(last+1:end);
    depth = depth + 1;
end
[indent, ~] = indentation( line );
if ~isempty( levels )
    level = find( levels(:, 1) - base <= indent & levels(:, 2) <= depth, 1, 'last' );
    if ~isempty( level )
        removed = levels(level, 1) - base;
        base = levels(level, 1);
        levels = levels(1:level, :);
        [~, last] = indentation( line, removed );
        line = line(last+1:end);
        map = map(last+1:end);
    elseif indent == 0 && markers
        levels = zeros( 0, 2 );
    end
end
while markers
    last = regexp( line, '^ {0,3}(?:[-+*]|[0-9]{1,9}[.)])(?:[ \t]+|$)', 'end', 'once' );
    if ~isempty( last )
        markerEnd = regexp( line, '^ {0,3}(?:[-+*]|[0-9]{1,9}[.)])', 'end', 'once' );
        if last - markerEnd > 4
            last = markerEnd + 1;
        end
        levels(end+1, :) = [base + last, depth]; %#ok<AGROW>
        line = line(last+1:end);
        map = map(last+1:end);
        newItem = true;
        while true
            last = regexp( line, '^ {0,3}>[ \t]?', 'end', 'once' );
            if isempty( last )
                break
            end
            line = line(last+1:end);
            map = map(last+1:end);
            depth = depth + 1;
        end
        base = levels(end, 1);
    else
        break
    end
end

end % containerContent

function [line, map, belongs] = blockContent( line, map, levels, depth )
%blockContent  Remove existing container prefixes from literal blocks
%
%   line = blockContent(line,map,levels,depth) removes existing container
%   prefixes from the character row vector line, leaving block contents
%   literal. map gives each character's original source index. Each row of
%   levels is [indentation,quoteDepth] for a list level, and depth is the
%   required blockquote depth. New list markers are not consumed.
%
%   [line,map] = blockContent(...) also returns the adjusted source map.
%
%   [line,map,belongs] = blockContent(...) also indicates whether the line
%   continues the required containers. Blank list lines can still belong.

[initialIndent, ~] = indentation( line );
belongs = true;
for ii = 1:depth
    last = regexp( line, '^ {0,3}>[ \t]?', 'end', 'once' );
    if isempty( last )
        belongs = false;
        return
    end
    line = line(last+1:end);
    map = map(last+1:end);
end
if ~isempty( levels )
    target = levels(end, 1);
    [indent, ~] = indentation( line );
    if indent >= target
        [~, last] = indentation( line, target );
        line = line(last+1:end);
        map = map(last+1:end);
    elseif depth == 0 || initialIndent < target
        belongs = all( line == ' ' | line == char( 9 ) );
    end
end

end % blockContent

function [columns, last] = indentation( line, limit )
%indentation  Count columns using four-column tab stops
%
%   columns = indentation(line) counts leading spaces and tabs in the
%   character row vector line. Tabs advance to the next four-column stop.
%
%   columns = indentation(line,limit) stops once the count reaches or
%   exceeds limit. A tab is consumed in full even when it crosses limit.
%   The default limit is Inf.
%
%   [columns,last] = indentation(...) also returns the index of the last
%   consumed whitespace character, or 0 when no characters were consumed.

if nargin < 2
    limit = Inf;
end
columns = 0;
last = 0;
while last < numel( line ) && columns < limit
    character = line(last+1);
    if character == ' '
        columns = columns + 1;
    elseif character == char( 9 )
        columns = columns + 4 - mod( columns, 4 );
    else
        break
    end
    last = last + 1;
end

end % indentation

function [marker, width, first, info] = fenceStart( line )
%fenceStart  Recognize a backtick or tilde fence with up to three spaces
%
%   marker = fenceStart(line) examines the character row vector line
%   after removing container prefixes. A fence starts with at least three
%   backticks or tildes, preceded by no more than three spaces.
%
%   [marker,width] = fenceStart(...) also returns the marker run length.
%   width=0 means no valid fence. A valid marker is a backtick or tilde.
%
%   [marker,width,first] = fenceStart(...) also returns the 1-based index
%   of the first marker character in line.
%
%   [marker,width,first,info] = fenceStart(...) also returns the trimmed
%   info text as a character row vector. Backtick fences cannot have
%   backticks in their info text.

marker = char( 0 );
width = 0;
first = 0;
info = '';
[beginning, finish] = regexp( line, '^ {0,3}(?:`{3,}|~{3,})', 'once' );
if isempty( beginning )
    return
end
first = find( line ~= ' ', 1 );
marker = line(first);
info = strtrim( line(finish+1:end) );
if marker == '`' && any( info == '`' )
    return
end
width = finish - first + 1;

end % fenceStart

function tf = fenceEnd( line, marker, width )
%fenceEnd  Require a sufficiently long matching run and a blank tail
%
%   tf = fenceEnd(line,marker,width) tests whether the character row vector
%   line closes a fence with the specified marker character and opening
%   run length width. Container prefixes must already be removed. A closer
%   permits up to three leading spaces, at least width matching markers,
%   and only spaces or tabs after the markers.

first = find( line ~= ' ', 1 );
tf = false;
if isempty( first ) || first > 4 || line(first) ~= marker
    return
end
last = first + repetitions( line, first ) - 1;
tf = last - first + 1 >= width && ...
    all( line(last+1:end) == ' ' | line(last+1:end) == char( 9 ) );

end % fenceEnd

function [ending, tf] = htmlBlockEnd( line, canOpen )
%htmlBlockEnd  Recognize CommonMark HTML blocks and their ending conditions
%
%   ending = htmlBlockEnd(line,canOpen) examines the character row vector
%   line after removing container prefixes. canOpen permits a complete
%   standalone HTML tag to start a block; other HTML block forms can
%   interrupt an existing paragraph.
%
%   [ending,tf] = htmlBlockEnd(...) also returns true when line starts an
%   HTML block. ending is a string regular expression for the closing
%   marker, matched without case sensitivity. An empty ending means the
%   block ends at a blank line. Check tf before using ending.

ending = "";
tf = true;
if ~isempty( regexpi( line, '^ {0,3}<(script|pre|style|textarea)(?:\s|>|$)', 'once' ) )
    tag = regexpi( line, '^ {0,3}<([a-z]+)', 'tokens', 'once' );
    ending = "</" + string( tag{1} ) + ">";
elseif ~isempty( regexp( line, '^ {0,3}<!--', 'once' ) )
    ending = "-->";
elseif ~isempty( regexp( line, '^ {0,3}<\?', 'once' ) )
    ending = "\?>";
elseif ~isempty( regexp( line, '^ {0,3}<!\[CDATA\[', 'once' ) )
    ending = "\]\]>";
elseif ~isempty( regexp( line, '^ {0,3}<![A-Z]', 'once' ) )
    ending = ">";
elseif ~isempty( regexpi( line, [ ...
        '^ {0,3}</?(?:address|article|aside|base|basefont|blockquote|', ...
        'body|caption|center|col|colgroup|dd|details|dialog|dir|div|dl|dt|', ...
        'fieldset|figcaption|figure|footer|form|frame|frameset|h[1-6]|', ...
        'head|header|hr|html|iframe|legend|li|link|main|menu|menuitem|nav|', ...
        'noframes|ol|optgroup|option|p|param|search|section|source|summary|', ...
        'table|tbody|td|tfoot|th|thead|title|tr|track|ul)(?:\s|/?>|$)'], ...
        'once' ) )
    % Block tags continue until a blank line, even when the tag is closed.
elseif canOpen
    first = find( line ~= ' ', 1 );
    last = 0;
    if ~isempty( first ) && first <= 4 && line(first) == '<'
        last = htmlTagEnd( line, first );
    end
    tf = last > 0 && all( line(last+1:end) == ' ' | line(last+1:end) == char( 9 ) );
else
    tf = false;
end

end % htmlBlockEnd

function tf = tableSeparator( line )
%tableSeparator  Test each pipe-separated cell for a GFM alignment marker
%
%   tf = tableSeparator(line) tests whether the character row vector line
%   is a table alignment row. Container prefixes must already be removed.
%   Cells contain hyphens with optional alignment colons. Leading and
%   trailing whitespace and optional outer pipes are ignored.

line = strtrim( line );
if startsWith( line, '|' )
    line = line(2:end);
end
if endsWith( line, '|' )
    line = line(1:end-1);
end
cells = strsplit( line, '|', 'CollapseDelimiters', false );
tf = ~isempty( line );
for ii = 1:numel( cells )
    tf = tf && ~isempty( regexp( cells{ii}, '^\s*:?-+:?\s*$', 'once' ) );
end

end % tableSeparator

function cells = tableCells( line, map )
%tableCells  Preserve escaped pipes while splitting independent cell inputs
%
%   cells = tableCells(line,map) splits a table row into independent inline
%   contexts. line is a character row vector with container prefixes
%   removed; map gives the original source index of each character.
%   Each returned cell contains a struct with text and positions fields.
%   Escaped pipes remain in the cell text and do not separate cells.

first = find( line ~= ' ' & line ~= char( 9 ), 1 );
last = find( line ~= ' ' & line ~= char( 9 ), 1, 'last' );
if isempty( first )
    cells = {};
    return
end
if line(first) == '|'
    first = first + 1;
end
if last >= first && line(last) == '|' && ~isescaped( line, last )
    last = last - 1;
end
line = line(first:last);
map = map(first:last);
pipes = find( line == '|' );
for ii = numel( pipes ):-1:1
    if isescaped( line, pipes(ii) )
        pipes(ii) = [];
    end
end
boundaries = [0, pipes, numel( line ) + 1];
cells = {};
for ii = 1:numel( boundaries )-1
    indices = boundaries(ii)+1:boundaries(ii+1)-1;
    cells{end+1} = struct( 'text', line(indices), 'positions', map(indices) ); %#ok<AGROW>
end

end % tableCells

function [ranges, contents] = inlineMath( text, positions, references, inLink )
%inlineMath  Scan syntax in parser order, letting math protect its contents
%
%   ranges = inlineMath(text,positions,references) recognizes math in one
%   inline context. text is a character row vector prepared by
%   markdownBlocks; positions maps each character to its original source
%   index. references is a string vector of normalized reference labels.
%   Each range is [startPos,endPos,type], using inclusive source indices
%   and type 1 for inline math or 2 for display math.
%
%   ranges = inlineMath(...,inLink) also indicates whether text is inside
%   an explicit link label. true suppresses bare URL autolink recognition.
%   The default is false.
%
%   [ranges,contents] = inlineMath(...) also returns a cell column vector
%   of formula content indices, excluding dollars and enclosing backticks.
%   Math and ordinary code protect their contents from further parsing.

if nargin < 4
    inLink = false;
end
ranges = zeros( 0, 3 );
contents = cell( 0, 1 );
ii = 1;
while ii <= numel( text )
    character = text(ii);
    if character == '$' && ~isescaped( text, ii )
        width = repetitions( text, ii );
        last = mathEnd( text, ii, width );
        if last > 0
            ranges(end+1, :) = [positions(ii), positions(last), width]; %#ok<AGROW>
            firstContent = ii + width;
            lastContent = last - width;
            if text(firstContent) == '`' && text(lastContent) == '`'
                firstContent = firstContent + 1;
                lastContent = lastContent - 1;
            end
            contents{end+1, 1} = positions(firstContent:lastContent); %#ok<AGROW>
            ii = last + 1;
        else
            ii = ii + width;
        end
        continue
    end
    if isescaped( text, ii )
        ii = ii + 1;
        continue
    end
    last = 0;
    if character == '`'
        last = codeEnd( text, ii );
        if last == 0
            last = ii + repetitions( text, ii ) - 1;
        end
    elseif character == '<'
        last = htmlTagEnd( text, ii );
        if last == 0
            tail = regexp( text(ii:end), ...
                '^<(?:[a-zA-Z][a-zA-Z0-9+.-]{1,31}:[^<>\s]*|[^<>\s]+@[^<>\s]+)>', ...
                'end', 'once' );
            if ~isempty( tail )
                last = ii + tail - 1;
            end
        end
    elseif character == '[' || (character == '!' && ii < numel( text ) && text(ii+1) == '[')
        image = character == '!';
        opening = ii + image;
        closing = bracketEnd( text, opening );
        if closing > 0
            last = linkEnd( text, opening, closing, references );
            if last > 0 && ~image
                [linkRanges, linkContents] = inlineMath( text(opening+1:closing-1), ...
                    positions(opening+1:closing-1), references, true );
                ranges = [ranges; linkRanges]; %#ok<AGROW>
                contents = [contents; linkContents]; %#ok<AGROW>
            end
        end
    elseif ~inLink
        % GFM autolinks consume URLs before interior dollars reach math.
        tail = regexp( text(ii:end), '^(?:(?:https?|ftp)://|www\.)[^\s<>]+', 'end', 'once' );
        if ~isempty( tail )
            url = text(ii:ii+tail-1);
            if ~isempty( regexp( url, '^(?:(?:https?|ftp)://[^/\s<>]+|www\.[^/]+\.[^/]+)', 'once' ) )
                while tail > 0 && any( text(ii+tail-1) == '?!.,:*_~' )
                    tail = tail - 1;
                end
                last = ii + tail - 1;
            end
        end
    end
    ii = max( ii + 1, last + 1 );
end

end % inlineMath

function last = mathEnd( text, first, width )
%mathEnd  Match native dollar and backtick boundaries without reparsing TeX
%
%   last = mathEnd(text,first,width) finds the closing delimiter for math
%   starting at the 1-based index first in the character row vector text.
%   width is the complete opening dollar run length: 1 for inline math or
%   2 for display math. text is one inline context without blank lines.
%   last includes the closing dollars; 0 indicates no valid match.
%   Dollar-backtick math relaxes the ordinary whitespace and digit rules.

last = 0;
n = numel( text );
after = first + width;
if width > 2 || (first > 1 && text(first-1) == '$') || after > n || ...
        (width == 1 && mathSpace( text(after) ))
    return
end
if text(after) == '`'
    for ii = after+1:n-width
        if text(ii) == '`' && text(ii+1) == '$' && repetitions( text, ii+1 ) == width
            if width == 2 || ii > after+1
                last = ii + width;
            end
            return
        end
    end
end
ii = after;
while ii <= n
    if text(ii) ~= '$' || isescaped( text, ii )
        ii = ii + 1;
        continue
    end
    runLength = repetitions( text, ii );
    if runLength == width
        hasContent = any( ~mathSpace( text(after:ii-1) ) );
        validLeft = width == 2 || (ii > after && ~mathSpace( text(ii-1) ));
        next = ii + width;
        validRight = width == 2 || next > n || text(next) < '0' || text(next) > '9';
        if hasContent && validLeft && validRight
            last = next - 1;
        end
        return
    end
    ii = ii + runLength;
end

end % mathEnd

function tf = mathSpace( characters )
%mathSpace  Use the cmark Unicode whitespace set for delimiter boundaries
%
%   tf = mathSpace(characters) tests a character scalar or array against
%   cmark's Unicode whitespace set. tf is a logical array of the same size
%   as characters, used to check math delimiter boundaries.

values = double( characters );
tf = ismember( values, [9 10 12 13 32 160 5760 8239 8287 12288] ) | ...
    (values >= 8192 & values <= 8202);

end % mathSpace

function last = codeEnd( text, first )
%codeEnd  Find equal backtick runs; backslashes inside code are literal
%
%   last = codeEnd(text,first) finds the closing backtick run for a code
%   span in the character row vector text. first is the 1-based index of
%   the opening run's first backtick. The closer must have the same run
%   length. last includes its final backtick; 0 indicates no match.
%   Backslashes inside code do not escape the closing backticks.

width = repetitions( text, first );
last = 0;
ii = first + width;
while ii <= numel( text )
    if text(ii) == '`'
        run = repetitions( text, ii );
        if run == width
            last = ii + run - 1;
            return
        end
        ii = ii + run;
    else
        ii = ii + 1;
    end
end

end % codeEnd

function last = htmlTagEnd( text, first )
%htmlTagEnd  Consume inline tags, comments, declarations, and CDATA
%
%   last = htmlTagEnd(text,first) finds complete inline HTML markup in the
%   character row vector text. first is the 1-based index of the opening
%   '<'. Tags, comments, declarations, processing instructions, and CDATA
%   are recognized. last is the final markup character's index, or 0 when
%   no complete markup starts at first.

tail = text(first:end);
pattern = ['^</?[A-Za-z][A-Za-z0-9-]*', ...
    '(?:\s+[A-Za-z_:][A-Za-z0-9_.:-]*', ...
    '(?:\s*=\s*(?:"[^"]*"|''[^'']*''|[^\s"''=<>`]+))?)*\s*/?>', ...
    '|^<!--[\s\S]*?-->|^<\?[\s\S]*?\?>', ...
    '|^<!\[CDATA\[[\s\S]*?\]\]>|^<![A-Z]+\s+[^>]*>'];
finish = regexp( tail, pattern, 'end', 'once' );
last = 0;
if ~isempty( finish )
    last = first + finish - 1;
end

end % htmlTagEnd

function last = bracketEnd( text, first )
%bracketEnd  Balance labels while honoring code, math, and escaped brackets
%
%   last = bracketEnd(text,first) balances a Markdown label in the
%   character row vector text. first is the 1-based index of its opening
%   '['. Nested brackets are counted; brackets protected by code, math,
%   or backslash escaping are skipped. last is the matching ']' index,
%   or 0 when the label is unclosed.

depth = 1;
last = 0;
ii = first + 1;
while ii <= numel( text )
    skip = 0;
    if ~isescaped( text, ii )
        switch text(ii)
            case '`'
                skip = codeEnd( text, ii );
            case '$'
                skip = mathEnd( text, ii, repetitions( text, ii ) );
            case '['
                depth = depth + 1;
            case ']'
                depth = depth - 1;
                if depth == 0
                    last = ii;
                    return
                end
        end
    end
    ii = max( ii + 1, skip + 1 );
end

end % bracketEnd

function last = linkEnd( text, opening, closing, references )
%linkEnd  Recognize valid inline or defined reference-link suffixes
%
%   last = linkEnd(text,opening,closing,references) recognizes a link
%   after its label has been balanced. text is a character row vector;
%   opening and closing are the 1-based '[' and ']' indices. references
%   is a string vector of normalized reference labels.
%   last is the final index of a valid inline or reference link, including
%   collapsed and shortcut references. It is 0 when no link is recognized.

last = 0;
next = closing + 1;
if next <= numel( text ) && text(next) == '('
    last = destinationEnd( text, next );
    if last > 0
        return
    end
end
label = text(opening+1:closing-1);
if next <= numel( text ) && text(next) == '['
    finish = find( text(next+1:end) == ']', 1 );
    if ~isempty( finish )
        finish = next + finish;
        reference = text(next+1:finish-1);
        if isempty( reference )
            reference = label;
        end
        if any( references == referenceKey( reference ) )
            last = finish;
            return
        end
    end
end
if any( references == referenceKey( label ) )
    last = closing;
end

end % linkEnd

function last = destinationEnd( text, first )
%destinationEnd  Parse a balanced destination followed by an optional title
%
%   last = destinationEnd(text,first) parses a link destination and
%   optional title in the character row vector text. first is the 1-based
%   index of the '(' before the destination. Bare destinations can contain
%   balanced parentheses; angle-bracket destinations end at '>'. Titles
%   can use double quotes, single quotes, or parentheses. last is the
%   final ')' index, or 0 when the destination or title is invalid.

last = 0;
ii = first + 1;
n = numel( text );
while ii <= n && isspace( text(ii) )
    ii = ii + 1;
end
if ii > n
    return
end
if text(ii) == '<'
    ii = ii + 1;
    while ii <= n && (text(ii) ~= '>' || isescaped( text, ii ))
        if text(ii) == newline() || text(ii) == '<'
            return
        end
        ii = ii + 1;
    end
    if ii > n
        return
    end
    ii = ii + 1;
else
    depth = 0;
    while ii <= n && ~isspace( text(ii) )
        if ~isescaped( text, ii )
            if text(ii) == '('
                depth = depth + 1;
            elseif text(ii) == ')'
                if depth == 0
                    last = ii;
                    return
                end
                depth = depth - 1;
            end
        end
        ii = ii + 1;
    end
    if depth ~= 0
        return
    end
end
beforeSpace = ii;
while ii <= n && isspace( text(ii) )
    ii = ii + 1;
end
if ii <= n && text(ii) == ')'
    last = ii;
    return
end
if ii == beforeSpace || ii > n || ~any( text(ii) == ['"', '''', '('] )
    return
end
delimiter = text(ii);
if delimiter == '('
    delimiter = ')';
end
ii = ii + 1;
while ii <= n && (text(ii) ~= delimiter || isescaped( text, ii ))
    ii = ii + 1;
end
ii = ii + 1;
while ii <= n && isspace( text(ii) )
    ii = ii + 1;
end
if ii <= n && text(ii) == ')'
    last = ii;
end

end % destinationEnd

function key = referenceKey( label )
%referenceKey  Fold case and collapse label whitespace for reference lookup
%
%   key = referenceKey(label) returns a string key for a reference label
%   supplied as a character vector or string scalar. It folds case to
%   lowercase, collapses whitespace runs to spaces, and trims the ends.

key = lower( strtrim( string( regexprep( label, '\s+', ' ' ) ) ) );

end % referenceKey

function tf = isescaped( text, first )
%isescaped  Test the parity of the immediately preceding backslash run
%
%   tf = isescaped(text,first) checks backslash escaping at the 1-based
%   index first in the character row vector text. tf is true when an odd
%   number of consecutive backslashes immediately precede that position.

ii = first - 1;
while ii > 0 && text(ii) == '\'
    ii = ii - 1;
end
tf = mod( first - ii - 1, 2 ) == 1;

end % isescaped

function width = repetitions( text, first )
%repetitions  Count a complete run of the character at first
%
%   width = repetitions(text,first) counts consecutive copies of the
%   character at the 1-based index first in the character row vector text.
%   first must identify a character in text; the run ends at the first
%   different character or the end of text.

last = first;
while last <= numel( text ) && text(last) == text(first)
    last = last + 1;
end
width = last - first;

end % repetitions
