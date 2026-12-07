function cmarkpost( doc, s, options )
%docmaker.cmarkpost  Postprocess XML from cmark-gfm
%
%   docmaker.cmarkpost(doc,s) modifies the XML DOM document doc in place.
%   It applies GitHub postprocessing and normalizes cmark-gfm MATLAB code
%   blocks.
%
%   docmaker.cmarkpost(...,"MathMode","plain") also replaces Markdown
%   emphasis tags with underscores inside dollar-delimited expressions.
%   Escaped dollars are restored as "$" for "off" or "plain", and as
%   "\$" for "typeset".
%
%   See also docmaker.cmarkpre, docmaker.githubpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

docmaker.githubpost( doc, s, "MathMode", options.MathMode )
normalizeMatlabCodeBlocks( doc )

end % cmarkpost

function normalizeMatlabCodeBlocks( doc )
%normalizeMatlabCodeBlocks  Normalize cmark-gfm MATLAB code blocks

pres = docmaker.list2array( doc.getElementsByTagName( "pre" ) );
for ii = 1:numel( pres )
    pre = pres(ii);
    codes = docmaker.list2array( pre.getElementsByTagName( "code" ) );
    if isempty( codes )
        continue
    end

    code = codes(1);
    if ~docmaker.hasclass( code, "language-matlab" )
        continue
    end

    % Remove a trailing newline from MATLAB code
    content = string( code.TextContent );
    if endsWith( content, newline() )
        code.TextContent = extractBefore( content, strlength( content ) );
    end

    % Avoid adding a second MATLAB highlight wrapper
    parent = pre.getParentNode();
    if isa( parent, "matlab.io.xml.dom.Element" ) && ...
            docmaker.hasclass( parent, "highlight-source-matlab" )
        continue
    end

    div = doc.createElement( "div" );
    div.setAttribute( "class", "highlight highlight-source-matlab" );
    parent.insertBefore( div, pre );
    div.appendChild( pre );
end

end % normalizeMatlabCodeBlocks
