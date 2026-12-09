function mathpost( doc, s, options )
%docmaker.mathpost  Restore protected mathematical expressions in XML
%
%   docmaker.mathpost(doc,s) modifies the XML document doc in place,
%   restoring tokens from the token-to-source map s as literal text.
%   Tokens in text, attributes, and comments are restored without parsing
%   their replacements as HTML.
%
%   docmaker.mathpost(doc,s,...,"MathMode",m) selects how tokens are
%   restored. "plain" (default) and "off" restore original source.
%   "typeset" restores text tokens as structured math spans for KaTeX.
%   Attribute and comment tokens always become original source text.
%
%   docmaker.mathpost(doc,s,...,"MathInfo",mathInfo) uses the third output
%   of docmaker.mathpre for formula contents and inline/display types.
%   Without this information, typeset mode removes delimiters from s.
%
%   See also docmaker.mathpre, docmaker.html2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "plain"
    options.MathInfo (1,1) struct = struct()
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

end % mathpost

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
