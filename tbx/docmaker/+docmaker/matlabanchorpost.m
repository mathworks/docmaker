function matlabanchorpost( doc, token, source )
%docmaker.matlabanchorpost  Restore protected HTML MATLAB anchors
%
%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    token (:,1) string
    source (:,1) string
end

for ii = 1:numel( token )
    fragment = docmaker.html2xml( source(ii) );
    anchor = fragment.getDocumentElement().getFirstChild();
    restoreAnchor( doc, char( token(ii) ), anchor, doc )
end

end % matlabanchorpost

function restoreAnchor( node, token, anchor, doc )
% Split text nodes and import the original anchor at each token position.

type = node.getNodeType();
if type == 3 || type == 4
    text = char( node.getData() );
    positions = strfind( text, token );
    if isempty( positions ), return, end
    parent = node.getParentNode();
    next = 1;
    for ii = 1:numel( positions )
        first = positions(ii);
        if first > next
            parent.insertBefore( ...
                doc.createTextNode( text(next:first-1) ), node );
        end
        parent.insertBefore( doc.importNode( anchor, true ), node );
        next = first + numel( token );
    end
    if next <= numel( text )
        parent.insertBefore( doc.createTextNode( text(next:end) ), node );
    end
    parent.removeChild( node );
    return
end
children = docmaker.list2array( node.getChildNodes() );
for ii = 1:numel( children )
    restoreAnchor( children(ii), token, anchor, doc )
end

end % restoreAnchor
