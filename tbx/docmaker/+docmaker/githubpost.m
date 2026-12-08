function githubpost( doc, s, options )
%docmaker.githubpost  Postprocess XML from GitHub Markdown API
%
%   docmaker.githubpost(doc,s) modifies the XML document doc in place. It
%   restores equation tokens from the token-to-source map s.
%
%   docmaker.githubpost(...,"MathMode","plain") also replaces Markdown
%   emphasis tags with underscores inside dollar-delimited expressions.
%   The same repair is used for "typeset", which restores equation tokens
%   in text as structured math spans for KaTeX. Tokens in attributes and
%   comments are restored as their original source text.
%
%   docmaker.githubpost(...,"MathInfo",mathInfo) uses the third output of
%   githubpre to preserve math types and remove Markdown container prefixes
%   from multiline formulas. Plain restoration still uses the source in s.
%
%   See also docmaker.githubpre, docmaker.html2xml, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
    options.MathInfo (1,1) struct = struct()
end

% GitHub MATLAB blocks already have the required highlight classes
% and trailing-newline behavior, so code normalization is unnecessary.

% Restore Markdown emphasis inside dollar-delimited math
switch options.MathMode
    case {"plain", "typeset"}
        restoreMathUnderscores( doc )
    otherwise
        % Do not repair Markdown emphasis in off mode.
end

% Restore equation source after converter-specific processing
tokens = fieldnames( s );
for ii = 1:numel( tokens )
    token = tokens{ii};
    formula = "";
    style = "";
    if options.MathMode == "typeset" && isfield( options.MathInfo, token )
        info = options.MathInfo.(token);
        formula = info.formula;
        style = info.type;
    elseif options.MathMode == "typeset"
        [formula, style] = mathFormula( s.(token) );
    end
    restoreToken( doc, token, s.(token), ...
        options.MathMode == "typeset", formula, style )
end

end % githubpost

function restoreMathUnderscores( doc )
%restoreMathUnderscores  Replace emphasis tags inside math with underscores

root = doc.getDocumentElement();
[text, emphasis, starts, ends] = flattenText( root );
ranges = findMathRanges( text );

for ii = 1:numel( emphasis )
    inMath = false;
    for jj = 1:size( ranges, 1 )
        contentStart = ranges(jj, 1) + ranges(jj, 3);
        contentEnd = ranges(jj, 2);
        if starts(ii) >= contentStart && ends(ii) <= contentEnd
            inMath = true;
            break
        end
    end
    if inMath
        unwrapEmphasis( doc, emphasis(ii) )
    end
end

end % restoreMathUnderscores

function [text, emphasis, starts, ends] = flattenText( node )
%flattenText  Flatten text nodes and record emphasis positions

text = '';
emphasis = matlab.io.xml.dom.Element.empty( 0, 1 );
starts = zeros( 0, 1 );
ends = zeros( 0, 1 );

nodeType = node.getNodeType();
if nodeType == 3 || nodeType == 4
    text = char( node.getNodeValue() );
    return
elseif nodeType ~= 1 && nodeType ~= 9
    text = char( 1 );
    return
end

isElement = nodeType == 1;
if isElement
    tag = lower( string( node.getTagName() ) );
    if ismember( tag, ["code", "pre"] )
        text = char( 1 );
        return
    end
    isBlock = ismember( tag, [ ...
        "article", "blockquote", "caption", "dd", "div", "dt", ...
        "figcaption", "figure", "h1", "h2", "h3", "h4", "h5", ...
        "h6", "li", "ol", "p", "section", "table", "tbody", ...
        "td", "tfoot", "th", "thead", "tr", "ul"]);
    if isBlock
        text = char( 1 );
    end
else
    tag = "";
    isBlock = false;
end

children = node.getChildNodes();
for ii = 0:children.Length-1
    child = children.item( ii );
    [childText, childEmphasis, childStarts, childEnds] = ...
        flattenText( child );
    offset = numel( text );
    text = [text, childText]; %#ok<AGROW>
    emphasis = [emphasis; childEmphasis]; %#ok<AGROW>
    starts = [starts; childStarts + offset]; %#ok<AGROW>
    ends = [ends; childEnds + offset]; %#ok<AGROW>
end

if tag == "em"
    emphasis(end+1, 1) = node;
    starts(end+1, 1) = 0;
    ends(end+1, 1) = numel( text );
end

if isBlock
    text = [text, char( 1 )];
end

end % flattenText

function ranges = findMathRanges( text )
%findMathRanges  Find paired single- and double-dollar delimiters

ranges = zeros( 0, 3 );
ii = 1;
while ii <= numel( text )
    if text(ii) ~= '$'
        ii = ii + 1;
        continue
    end

    if ii < numel( text ) && text(ii+1) == '$'
        width = 2;
    else
        width = 1;
    end

    closing = findClosingDelimiter( text, ii + width, width );
    if closing == 0
        ii = ii + width;
        continue
    end

    ranges(end+1, :) = [ii - 1, closing - 1, width]; %#ok<AGROW>
    ii = closing + width;
end

end % findMathRanges

function closing = findClosingDelimiter( text, start, width )
%findClosingDelimiter  Find the closing dollar delimiter

closing = 0;
ii = start;
while ii <= numel( text )
    if text(ii) == char( 1 )
        return
    end
    if text(ii) == '$'
        if width == 2
            if ii < numel( text ) && text(ii+1) == '$'
                closing = ii;
                return
            end
        else
            previousIsDollar = ii > 1 && text(ii-1) == '$';
            nextIsDollar = ii < numel( text ) && text(ii+1) == '$';
            if ~previousIsDollar && ~nextIsDollar
                closing = ii;
                return
            end
        end
    end
    ii = ii + 1;
end

end % findClosingDelimiter

function unwrapEmphasis( doc, emphasis )
%unwrapEmphasis  Replace an emphasis element with underscore text

parent = emphasis.getParentNode();
parent.insertBefore( doc.createTextNode( "_" ), emphasis );
while emphasis.hasChildNodes()
    parent.insertBefore( emphasis.getFirstChild(), emphasis );
end
parent.insertBefore( doc.createTextNode( "_" ), emphasis );
parent.removeChild( emphasis );

end % unwrapEmphasis

function restoreToken( node, token, replacement, structured, formula, style )
%restoreToken  Restore source text or insert math spans at token positions

nodeType = node.getNodeType();
if structured && (nodeType == 3 || nodeType == 4)
    insertMathSpans( node, token, formula, style )
    return
end
if nodeType == 3 || nodeType == 4 || nodeType == 8
    node.setData( char( replace( string( node.getData() ), ...
        token, replacement ) ) )
    return
elseif nodeType == 2
    node.setNodeValue( char( replace( string( node.getNodeValue() ), ...
        token, replacement ) ) )
    return
elseif nodeType == 1
    attributes = node.getAttributes();
    for ii = 0:attributes.Length-1
        restoreToken( attributes.item( ii ), token, replacement, false, formula, style )
    end
end

% Take a snapshot because inserting spans replaces the original text node.
children = docmaker.list2array( node.getChildNodes() );
for ii = 1:numel( children )
    restoreToken( children(ii), token, replacement, structured, formula, style )
end

end % restoreToken

function insertMathSpans( node, token, formula, style )
%insertMathSpans  Split text around tokens without parsing TeX as markup

text = char( node.getData() );
positions = strfind( text, token );
if isempty( positions ), return, end

doc = node.getOwnerDocument();
parent = node.getParentNode();
nextPosition = 1;
for ii = 1:numel( positions )
    position = positions(ii);
    if position > nextPosition
        parent.insertBefore( ...
            doc.createTextNode( text(nextPosition:position-1) ), node );
    end
    span = doc.createElement( "span" );
    span.setAttribute( "class", "math" );
    span.setAttribute( "data-math-style", style );
    span.appendChild( doc.createTextNode( formula ) );
    parent.insertBefore( span, node );
    nextPosition = position + numel( token );
end
if nextPosition <= numel( text )
    parent.insertBefore( doc.createTextNode( text(nextPosition:end) ), node );
end
parent.removeChild( node );

end % insertMathSpans

function [formula, style] = mathFormula( source )
%mathFormula  Remove math delimiters while retaining literal TeX contents

source = regexprep( char( source ), '\r\n|\r', newline() );
fence = regexp( source, '^(`{3,}|~{3,})[^\n]*(?:\n|$)', 'tokens', 'once' );
if ~isempty( fence )
    style = "display";
    first = regexp( source, '\n', 'once' );
    if isempty( first ), formula = ''; return, end
    formula = source(first+1:end);
    closer = ['(?:^|(?<=\n)) {0,3}', fence{1}(1), '{', ...
        num2str( numel( fence{1} ) ), ',}[ \t]*$'];
    formula = regexprep( formula, closer, '' );
    if ~isempty( formula ) && formula(end) ~= newline()
        formula(end+1) = newline();
    end
else
    width = 1 + startsWith( source, '$$' );
    types = ["inline", "display"];
    style = types(width);
    formula = source(width+1:end-width);
    if startsWith( formula, '`' ) && endsWith( formula, '`' )
        formula = formula(2:end-1);
    end
end

end % mathFormula
