function gitlabpost( doc, s, options )
%docmaker.gitlabpost  Postprocess XML from the GitLab Markdown API
%
%   docmaker.gitlabpost(doc,s) modifies the XML DOM document doc in place.
%   It removes lazy loading of images and empty anchors, and normalizes
%   MATLAB code blocks. It restores any dollar placeholder recorded in s.
%
%   Inline and display math spans are replaced with dollar-delimited text
%   in "off" and "plain" modes. In "typeset", recognized math spans and
%   math code/pre elements become structured spans for KaTeX.
%
%   Escaped dollar signs are replaced with "$" in every mode.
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

% Normalize MATLAB code blocks
docmaker.normalizecode( doc, "div", "markdown-code-block", ...
    "pre", "language-matlab" )

% Unwrap escaped dollar spans marked by the GitLab Markdown API
spans = docmaker.list2array( doc.getElementsByTagName( "span" ) );
for ii = 1:numel( spans )
    span = spans(ii);
    if span.hasAttribute( "data-escaped-char" ) && ...
            string( span.TextContent ) == "$"
        text = doc.createTextNode( span.TextContent );
        span.getParentNode().replaceChild( text, span );
    end
end

% Render only the math recognized by GitLab; do not scan ordinary dollars.
if options.MathMode == "typeset"
    normalizeMath( doc )
    return
end

% Restore dollar delimiters around GitLab math spans in off/plain modes.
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

function normalizeMath( doc )
%normalizeMath  Give GitLab's math wrappers a common rendering convention

elements = docmaker.list2array( doc.getElementsByTagName( "*" ) );
for ii = 1:numel( elements )
    element = elements(ii);
    if ~docmaker.hasclass( element, "js-render-math" )
        continue
    end
    style = string( element.getAttribute( "data-math-style" ) );
    if ~ismember( style, ["inline", "display"] )
        continue
    end
    source = string( element.TextContent );
    if style == "display"
        % GitLab retains one enclosing backtick pair in display backtick math.
        source = regexprep( source, '^(\s*)`([\s\S]*)`(\s*)$', '$1$2$3' );
    end
    if string( element.getTagName() ) == "span"
        span = element;
    else
        % Math code/pre wrappers must not receive ordinary code-block styling.
        span = doc.createElement( "span" );
        span.setAttribute( "data-math-style", style );
        element.getParentNode().replaceChild( span, element );
    end
    span.setAttribute( "class", "math" );
    span.TextContent = source;
end

end % normalizeMath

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
