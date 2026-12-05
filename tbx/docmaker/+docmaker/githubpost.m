function githubpost( doc, s, options )
%docmaker.githubpost  Postprocess XML from GitHub Markdown API or cmark-gfm
%
%   docmaker.githubpost(doc,s) modifies XML document doc in place. It does
%   this by normalizing GitHub and cmark-gfm MATLAB code blocks and
%   restoring escaped-dollar tokens described by s.
%
%   docmaker.githubpost(...,"Interpreter","latex") also replaces Markdown
%   emphasis tags with underscores inside dollar-delimited expressions.
%   Escaped dollars are restored as "$" for "none" (default) or "\$" for
%   "latex".
%
%   See also docmaker.githubpre, docmaker.html2xml, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.Interpreter (1,1) string {mustBeMember( ...
        options.Interpreter, ["latex", "none"])} = "none"
end

% Normalize MATLAB code blocks
normalizeMatlabCodeBlocks( doc )

% Restore Markdown emphasis inside dollar-delimited math
if options.Interpreter == "latex"
    restoreMathUnderscores( doc )
end

% Restore escaped dollar signs
if s.escapedDollarToken ~= ""
    if options.Interpreter == "latex"
        replacement = "\$";
    else
        replacement = "$";
    end
    restoreToken( doc, s.escapedDollarToken, replacement )
end

end % githubpost

function normalizeMatlabCodeBlocks( doc )
%normalizeMatlabCodeBlocks  Normalize GitHub and cmark MATLAB code blocks

pres = docmaker.list2array( doc.getElementsByTagName( "pre" ) );
for ii = 1:numel( pres )
    pre = pres(ii);
    codes = docmaker.list2array( pre.getElementsByTagName( "code" ) );
    parent = pre.getParentNode();
    hasGitHubWrapper = isa( parent, "matlab.io.xml.dom.Element" ) && ...
        docmaker.hasclass( parent, "highlight-source-matlab" );
    isMatlab = hasGitHubWrapper;
    if ~isempty( codes )
        code = codes(1);
        % cmark-gfm identifies MATLAB code with this language class.
        isCmarkMatlab = docmaker.hasclass( code, "language-matlab" );
        isMatlab = isMatlab || isCmarkMatlab;
    end
    if pre.hasAttribute( "lang" )
        isMatlab = isMatlab || ...
            lower( string( pre.getAttribute( "lang" ) ) ) == "matlab";
    end
    if ~isMatlab
        continue
    end

    % Remove a trailing newline from MATLAB code
    if ~isempty( codes )
        content = string( code.TextContent );
        if endsWith( content, newline() )
            code.TextContent = extractBefore( content, strlength( content ) );
        end
    end

    % Avoid adding a second MATLAB highlight wrapper
    if hasGitHubWrapper
        continue
    end

    div = doc.createElement( "div" );
    div.setAttribute( "class", "highlight highlight-source-matlab" );
    parent.insertBefore( div, pre );
    div.appendChild( pre );
end

end % normalizeMatlabCodeBlocks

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

function restoreToken( node, token, replacement )
%restoreToken  Restore escaped-dollar tokens in XML content

nodeType = node.getNodeType();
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
        restoreToken( attributes.item( ii ), token, replacement )
    end
end

children = node.getChildNodes();
for ii = 0:children.Length-1
    restoreToken( children.item( ii ), token, replacement )
end

end % restoreToken
