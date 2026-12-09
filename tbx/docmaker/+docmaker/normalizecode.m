function normalizecode( doc, conTag, conClass, codeTag, codeClass )
%docmaker.normalizecode  Normalize MATLAB code blocks to GitHub conventions
%
%   docmaker.normalizecode(doc,conTag,conClass,codeTag,codeClass)
%   modifies the XML document doc in place. It selects containers by tag
%   and class, then recognizes MATLAB code through descendants with the
%   specified code tag and class. conTag and codeTag must not be empty.
%   Specify an empty class to match any element.
%
%   GitHub conventions use a div with the classes "highlight" and
%   "highlight-source-matlab", containing a pre element. Non-div containers
%   are placed in a new div.
%
%   See also docmaker.cmarkpost, docmaker.gitlabpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    conTag (1,1) string {mustBeNonzeroLengthText}
    conClass (1,1) string
    codeTag (1,1) string {mustBeNonzeroLengthText}
    codeClass (1,1) string
end

% Snapshot the containers before wrapping changes the document tree.
containers = docmaker.list2array( doc.getElementsByTagName( conTag ) );

for ii = 1:numel( containers )

    % Filter containers by class when one is specified.
    container = containers(ii);
    if conClass ~= "" && ~docmaker.hasclass( container, conClass )
        continue % no matching container, skip
    end

    % Find descendants with the requested code tag and class.
    codes = docmaker.list2array( container.getElementsByTagName( codeTag ) );
    hasCode = false; % initialize
    for jj = 1:numel( codes )
        code = codes(jj);
        if codeClass == "" || docmaker.hasclass( code, codeClass )
            hasCode = true; % matching code
            if endsWith( string( code.TextContent ), newline() )
                removeFinalLf( code ); % trim
            end
        end
    end
    if hasCode == false
        continue % no matching code, skip
    end

    % Put the classes on a div containing the whole code block.
    switch conTag
        case "div"
            wrapper = container;
        otherwise
            parent = container.getParentNode();
            wrapper = doc.createElement( "div" );
            parent.insertBefore( wrapper, container );
            wrapper.appendChild( container );
    end

    % Apply GitHub styling and identify MATLAB input for docrun.
    docmaker.addclass( wrapper, "highlight" )
    docmaker.addclass( wrapper, "highlight-source-matlab" )

end

end % normalizecode

function found = removeFinalLf( node )
%removeFinalLf  Trim the final text node without flattening nested markup

found = false; % initialize

switch node.getNodeType()

    case {3,4} % Text or CDATA

        content = string( node.getData() );
        found = endsWith( content, newline() );
        if found
            node.setData( extractBefore( content, strlength( content ) ) );
        end

    otherwise

        % Search backward through nested elements
        child = node.getLastChild();
        while ~isempty( child )
            found = removeFinalLf( child );
            if found, return, end
            child = child.getPreviousSibling();
        end

end

end % removeFinalLf
