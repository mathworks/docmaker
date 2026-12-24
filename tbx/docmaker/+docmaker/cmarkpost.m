function cmarkpost( doc )
%docmaker.cmarkpost  Postprocess XML from native cmark-gfm conversion
%
%   docmaker.cmarkpost(doc) modifies the XML document doc in place. It
%   normalizes MATLAB code blocks.
%
%   See also: docmaker.html2xml, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
end

docmaker.normalizecode( doc, "pre", "", "code", "language-matlab" )

end % cmarkpost
