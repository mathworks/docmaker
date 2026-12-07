function cmarkpost( doc, s, options )
%CMARKPOST - Postprocess XML from native cmark-gfm conversion
%   CMARKPOST(DOC,S) normalizes MATLAB code blocks in DOC. S is the empty
%   conversion state returned by CMARKPRE.
%
%   CMARKPOST(...,MathMode=M) also restores escaped prose dollars. Plain
%   mode emits literal dollars; typeset mode retains a backslash for
%   MathJax. Native math source requires no Markdown emphasis repair.
%
%   See also cmarkpre, md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct %#ok<INUSA> Shared converter state; native math needs none.
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

restoreEscapedDollars( doc, options.MathMode )
normalizeMatlabCodeBlocks( doc )

end % cmarkpost

function restoreEscapedDollars( doc, mathMode )
%restoreEscapedDollars - Unwrap the native parser's escaped-dollar markers

spans = docmaker.list2array( doc.getElementsByTagName( "span" ) );
for ii = 1:numel( spans )
    span = spans(ii);
    if ~span.hasAttribute( "data-escaped-dollar" )
        continue
    end
    dollar = "$";
    if mathMode == "typeset"
        dollar = "\$";
    end
    text = doc.createTextNode( dollar );
    span.getParentNode().replaceChild( text, span );
end

end % restoreEscapedDollars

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
