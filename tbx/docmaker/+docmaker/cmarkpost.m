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

docmaker.normalizecode( doc, "pre", "", "code", "language-matlab" )

end % cmarkpost
