function normalizecode( doc, conTag, conClass, codeTag, codeClass )
%docmaker.normalizecode  Normalize MATLAB code blocks to GitHub conventions
%
%   docmaker.normalizecode(doc,conTag,conClass,codeTag,codeClass)
%   modifies the XML document doc in place. It selects containers by tag
%   and class, then recognizes MATLAB code through descendants with the
%   specified code tag and class. An empty class matches any element.
%
%   GitHub conventions use a div with the classes "highlight" and
%   "highlight-source-matlab", containing a pre element. Non-div containers
%   are placed in a new div.
%
%   See also docmaker.cmarkpost, docmaker.gitlabpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    conTag (1,1) string
    conClass (1,1) string
    codeTag (1,1) string
    codeClass (1,1) string
end

containers = docmaker.list2array( doc.getElementsByTagName( conTag ) );
for ii = 1:numel( containers )
    container = containers(ii);
    if conClass ~= "" && ...
            ~docmaker.hasclass( container, conClass )
        continue
    end

    codes = docmaker.list2array( container.getElementsByTagName( codeTag ) );
    isMatlab = false;
    for jj = 1:numel( codes )
        if codeClass == "" || docmaker.hasclass( codes(jj), codeClass )
            isMatlab = true;
            removeFinalLf( codes(jj) );
        end
    end
    if ~isMatlab
        continue
    end

    if container.TagName == "div"
        wrapper = container;
    else
        parent = container.getParentNode();
        wrapper = doc.createElement( "div" );
        parent.insertBefore( wrapper, container );
        wrapper.appendChild( container );
    end

    docmaker.addclass( wrapper, "highlight" )
    docmaker.addclass( wrapper, "highlight-source-matlab" )
end

end % normalizecode

function found = removeFinalLf( node )
%removeFinalLf  Trim the final text node without flattening nested markup

found = false;
nodeType = node.getNodeType();
if nodeType == 3 || nodeType == 4
    content = string( node.getData() );
    found = strlength( content ) > 0;
    if endsWith( content, newline() )
        node.setData( extractBefore( content, strlength( content ) ) );
    end
    return
end

child = node.getLastChild();
while ~isempty( child )
    found = removeFinalLf( child );
    if found
        return
    end
    child = child.getPreviousSibling();
end

end % removeFinalLf
