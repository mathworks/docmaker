function mathpost( doc, token, source, content, mathType, options )
%docmaker.mathpost  Restore protected mathematical expressions in XML
%
%   docmaker.mathpost(doc,token,source,content,mathType) modifies the XML
%   document doc in place, restoring the expression outputs returned by
%   docmaker.mathpre.
%   Tokens in text, attributes, and comments are restored without parsing
%   their replacements as HTML.
%
%   docmaker.mathpost(doc,token,source,content,mathType,...,"MathMode",m)
%   selects how tokens are restored. "plain" (default) restores source
%   text, replacing math fences with double-dollar delimiters. "off"
%   restores original source.
%   "typeset" restores text tokens as structured math spans for KaTeX.
%   Attribute and comment tokens always become original source text.
%
%   See also docmaker.mathpre, docmaker.html2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    token (:,1) string
    source (:,1) string
    content (:,1) string
    mathType (:,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "plain"
end

% Restore equation source after converter-specific processing
for ii = 1:numel( token )
    textSource = source(ii);
    if options.MathMode == "plain" && ...
            (startsWith( textSource, "```" ) || startsWith( textSource, "~~~" ))
        textSource = "$$" + newline() + content(ii) + "$$";
    end
    restoreToken( doc, char( token(ii) ), source(ii), ...
        textSource, options.MathMode == "typeset", content(ii), mathType(ii) )
end

end % mathpost

function restoreToken( node, token, replacement, textReplacement, structured, content, style )
%restoreToken  Restore source text or insert math spans at token positions

nodeType = node.getNodeType();
if structured && (nodeType == 3 || nodeType == 4)
    insertMathSpans( node, token, content, style )
    return
end
if nodeType == 3 || nodeType == 4
    node.setData( char( replace( string( node.getData() ), ...
        token, textReplacement ) ) )
    return
elseif nodeType == 8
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
        restoreToken( attributes.item( ii ), token, replacement, ...
            replacement, false, content, style )
    end
end

% Take a snapshot because inserting spans replaces the original text node.
children = docmaker.list2array( node.getChildNodes() );
for ii = 1:numel( children )
    restoreToken( children(ii), token, replacement, ...
        textReplacement, structured, content, style )
end

end % restoreToken

function insertMathSpans( node, token, content, style )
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
    span.appendChild( doc.createTextNode( content ) );
    parent.insertBefore( span, node );
    nextPosition = position + numel( token );
end
if nextPosition <= numel( text )
    parent.insertBefore( doc.createTextNode( text(nextPosition:end) ), node );
end
parent.removeChild( node );

end % insertMathSpans
