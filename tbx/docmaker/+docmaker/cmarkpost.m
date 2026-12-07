function cmarkpost( doc, options )
%docmaker.cmarkpost  Postprocess XML from native cmark-gfm conversion
%
%   docmaker.cmarkpost(doc) modifies the XML document doc in place. It
%   normalizes MATLAB code blocks.
%
%   See also docmaker.html2xml, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off" %#ok<INUSA>
end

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
