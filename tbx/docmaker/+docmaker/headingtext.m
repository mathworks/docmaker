function [text, found] = headingtext( doc )
%headingtext  Get the first document heading as plain text

%   Copyright 2027 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
end

headings = doc.getElementsByTagName( "h1" );
for ii = 1:headings.Length
    heading = headings.node( ii );
    if ~inFootnotes( heading )
        heading = heading.cloneNode( true );
        anchors = docmaker.list2array( heading.getElementsByTagName( "a" ) );
        for anchor = reshape( anchors, 1, [] )
            if anchor.hasAttribute( "data-footnote-ref" )
                anchor.getParentNode().removeChild( anchor );
            end
        end
        text = docmaker.removeemojis( heading.TextContent );
        found = true;
        return
    end
end

text = "";
found = false;

end % headingtext

function tf = inFootnotes( node )

tf = false;
ancestor = node.getParentNode();
while isa( ancestor, "matlab.io.xml.dom.Element" )
    if ancestor.getTagName() == "section" && ancestor.hasAttribute( "data-footnotes" )
        tf = true;
        return
    end
    ancestor = ancestor.getParentNode();
end

end % inFootnotes
