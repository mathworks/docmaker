function gitlabpost( doc, s, options )
%docmaker.gitlabpost  Postprocess XML from the GitLab Markdown API
%
%   docmaker.gitlabpost(doc,s) modifies the XML DOM document doc in place.
%   It removes lazy loading of images and empty anchors, and normalizes
%   MATLAB code blocks. It restores any dollar placeholder recorded in s.
%
%   Inline and display math spans are replaced with text surrounded by
%   dollar-sign delimiters: "$" for inline math and "$$" for display math.
%   This preserves source in "plain" mode or prepares expressions for
%   the renderer in "typeset" mode.
%
%   Escaped dollar signs are replaced with "$" for "off" or "plain", and
%   with "\$" for "typeset". MathJax is configured with "processEscapes"
%   true.
%
%   See also docmaker.html2xml, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

% Restore dollar placeholders
if isfield( s, "mathDollarPlaceholder" ) && ...
        s.mathDollarPlaceholder ~= ""
    restorePlaceholder( doc, s.mathDollarPlaceholder )
end

% Promote image URLs out of GitLab's lazy-loading attributes
images = docmaker.list2array( doc.getElementsByTagName( "img" ) );
for ii = 1:numel( images )
    image = images(ii);
    if image.hasAttribute( "data-src" )
        image.setAttribute( "src", image.getAttribute( "data-src" ) )
        image.removeAttribute( "data-src" )
    end
    if image.hasAttribute( "decoding" ) && ...
            string( image.getAttribute( "decoding" ) ) == "async"
        image.removeAttribute( "decoding" )
    end
    removeLazyClass( image )
end

% Remove empty anchors
anchors = docmaker.list2array( doc.getElementsByTagName( "a" ) );
for ii = 1:numel( anchors )
    anchor = anchors(ii);
    if ~anchor.hasChildNodes
        anchor.getParentNode().removeChild( anchor );
    end
end

% Adjust MATLAB code blocks
pres = docmaker.list2array( doc.getElementsByTagName( "pre" ) );
for ii = 1:numel( pres )
    pre = pres(ii);
    if docmaker.hasclass( pre, "highlight" ) && ...
            docmaker.hasclass( pre, "language-matlab" )
        div = getCodeBlock( pre );
        if ~isempty( div )
            docmaker.addclass( div, "highlight" )
            docmaker.addclass( div, "highlight-source-matlab" )
        end
    end
end

% Unwrap escaped dollar spans marked by the GitLab Markdown API
spans = docmaker.list2array( doc.getElementsByTagName( "span" ) );
for ii = 1:numel( spans )
    span = spans(ii);
    if span.hasAttribute( "data-escaped-char" ) && ...
            string( span.TextContent ) == "$"
        switch options.MathMode
            case "typeset"
                text = doc.createTextNode( "\" + span.TextContent );
            case {"off", "plain"}
                text = doc.createTextNode( span.TextContent );
        end
        span.getParentNode().replaceChild( text, span );
    end
end

% Restore dollar delimiters around GitLab math spans
spans = docmaker.list2array( doc.getElementsByTagName( "span" ) );
for ii = 1:numel( spans )
    span = spans(ii);
    if docmaker.hasclass( span, "js-render-math" )
        switch string( span.getAttribute( "data-math-style" ) )
            case "inline"
                delimiter = "$";
            case "display"
                delimiter = "$$";
            otherwise
                continue
        end
        math = string( span.TextContent );
        text = doc.createTextNode( delimiter + math + delimiter );
        span.getParentNode().replaceChild( text, span );
    end
end

end % gitlabpost

function restorePlaceholder( node, placeholder )
%restorePlaceholder  Restore masked dollar signs in XML content

nodeType = node.getNodeType();
if nodeType == 3 || nodeType == 4 || nodeType == 8
    node.setData( char( replace( string( node.getData() ), ...
        placeholder, "$" ) ) )
    return
elseif nodeType == 2
    node.setNodeValue( char( replace( string( node.getNodeValue() ), ...
        placeholder, "$" ) ) )
    return
elseif nodeType == 1
    attributes = node.getAttributes();
    for ii = 0:attributes.Length-1
        restorePlaceholder( attributes.item( ii ), placeholder )
    end
end

children = node.getChildNodes();
for ii = 0:children.Length-1
    restorePlaceholder( children.item( ii ), placeholder )
end

end % restorePlaceholder

function removeLazyClass( image )
%removeLazyClass  Remove the GitLab lazy-load class from an image

if ~image.hasAttribute( "class" )
    return
end

classes = string( strsplit( string( image.getAttribute( "class" ) ), " " ) );
classes(classes == "" | classes == "lazy") = [];
if isempty( classes )
    image.removeAttribute( "class" )
else
    image.setAttribute( "class", strjoin( classes, " " ) )
end

end % removeLazyClass

function div = getCodeBlock( element )
%getCodeBlock  Get the GitLab div containing a MATLAB code block

if ~isa( element, "matlab.io.xml.dom.Element" )
    div = [];
elseif element.TagName == "div" && ...
        docmaker.hasclass( element, "markdown-code-block" )
    div = element;
else
    div = getCodeBlock( element.getParentNode() );
end

end % getCodeBlock
