function [md, token, source] = matlabanchorpre( md )
%docmaker.matlabanchorpre  Protect raw HTML MATLAB anchors for cmark
%
%   [md,token,source] = docmaker.matlabanchorpre(md) replaces complete,
%   XML-compatible MATLAB anchors outside code and comments with tokens.
%
%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

source = strings( 0, 1 );
text = char( md );
blocked = codeBlocks( text );
ranges = zeros( 0, 2 );
ii = 1;
while ii <= numel( text )
    if blocked(ii)
        ii = ii + 1;
        continue
    end
    if text(ii) == char( 92 )
        ii = ii + 2;
        continue
    end
    if text(ii) == '`'
        ii = skipCodeSpan( text, ii );
        continue
    end
    if text(ii) ~= '<'
        ii = ii + 1;
        continue
    end
    if startsWith( string( text(ii:end) ), "<!--" )
        ending = strfind( text(ii:end), '-->' );
        if isempty( ending ), break, end
        ii = ii + ending(1) + 2;
        continue
    end
    % Quoted attribute values may contain angle brackets.
    tag = regexp( text(ii:end), ...
        '^<[/]?[A-Za-z](?:[^<>"'']|"[^"]*"|''[^'']*'')*>', ...
        'match', 'once' );
    if isempty( tag )
        ii = ii + 1;
        continue
    end
    name = regexp( tag, '^<([A-Za-z][A-Za-z0-9]*)', ...
        'tokens', 'once' );
    if ~isempty( name ) && ismember( lower( string( name{1} ) ), ...
            ["script", "style", "textarea", "pre"] )
        ending = regexpi( text(ii:end), ...
            '</' + string( name{1} ) + '\s*>', 'end', 'once' );
        if isempty( ending ), break, end
        ii = ii + ending;
        continue
    end
    if ~isempty( regexpi( tag, '^<a(?=\s|>)', 'once' ) )
        ending = regexpi( text(ii:end), '</a\s*>', 'end', 'once' );
        if ~isempty( ending )
            fragment = string( text(ii:ii+ending-1) );
            if isMatlabAnchor( fragment )
                ranges(end+1, :) = [ii, ii+ending-1]; %#ok<AGROW>
                source(end+1, 1) = fragment; %#ok<AGROW>
                ii = ii + ending;
                continue
            end
        end
    end
    ii = ii + numel( tag );
end

prefix = "DOCMAKER_MATLAB_ANCHOR_";
while contains( md, prefix )
    prefix = prefix + "X";
end
token = prefix + string( (1:size( ranges, 1 ))' ) + "_END";
for ii = size( ranges, 1 ):-1:1
    text = [text(1:ranges(ii, 1)-1), char( token(ii) ), ...
        text(ranges(ii, 2)+1:end)];
end
md = string( text );

end % matlabanchorpre

function tf = isMatlabAnchor( fragment )
% Accept a single well-formed anchor with a MATLAB destination.

tf = false;
try
    doc = docmaker.html2xml( fragment );
catch
    return
end
root = doc.getDocumentElement();
anchor = root.getFirstChild();
if isempty( anchor ) || anchor.getNodeType() ~= 1 || ...
        ~strcmpi( anchor.TagName, "a" ) || ...
        root.getChildNodes().Length ~= 1 || ...
        ~anchor.hasAttribute( "href" )
    return
end
if anchor.getElementsByTagName( "a" ).Length > 0
    return
end
tf = startsWith( string( anchor.getAttribute( "href" ) ), ...
    "matlab:", "IgnoreCase", true );

end % isMatlabAnchor

function next = skipCodeSpan( text, first )
% Only equal-length backtick runs close a code span.

[starts, ends] = regexp( text(first:end), '`+' );
width = ends(1);
closing = find( ends(2:end) - starts(2:end) + 1 == width, 1 );
if isempty( closing )
    next = first + width;
else
    next = first + ends(closing+1);
end

end % skipCodeSpan

function blocked = codeBlocks( text )
% Mark fenced and indented code, including common container prefixes.

blocked = false( size( text ) );
[breakStarts, breakEnds] = regexp( text, '\r\n|\r|\n' );
starts = [1, breakEnds + 1];
ends = [breakStarts - 1, numel( text )];
fence = '';
width = 0;
for ii = 1:numel( starts )
    line = text(starts(ii):ends(ii));
    % Remove blockquote and list markers before recognizing fences.
    line = regexprep( line, '^(?: {0,3}>[ \t]?)+', '' );
    line = regexprep( line, ...
        '^ {0,3}(?:[-+*]|[0-9]{1,9}[.)])[ \t]+', '' );
    run = regexp( line, '^ {0,3}(`{3,}|~{3,})(.*)$', ...
        'tokens', 'once' );
    if ~isempty( fence )
        blocked(starts(ii):ends(ii)) = true;
        if ~isempty( run ) && run{1}(1) == fence && ...
                numel( run{1} ) >= width && ...
                isempty( strtrim( run{2} ) )
            fence = '';
        end
    elseif ~isempty( run ) && ...
            (run{1}(1) == '~' || ~contains( run{2}, '`' ))
        fence = run{1}(1);
        width = numel( run{1} );
        blocked(starts(ii):ends(ii)) = true;
    elseif ~isempty( regexp( line, '^( {4}|\t)', 'once' ) )
        blocked(starts(ii):ends(ii)) = true;
    end
end

end % codeBlocks
