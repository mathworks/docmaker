function cmarkpost( doc, s, options )
%docmaker.cmarkpost  Postprocess XML from cmark-gfm
%
%   docmaker.cmarkpost(doc,s) modifies XML document doc in place by
%   applying the postprocessing shared with GitHub Markdown API output.
%
%   docmaker.cmarkpost(...,"Interpreter","latex") also restores
%   Markdown emphasis inside dollar-delimited math. Escaped dollars are
%   restored as "$" for "none" (default) or "\$" for "latex".
%
%   See also docmaker.cmarkpre, docmaker.githubpost

%   Copyright 2026 The MathWorks, Inc.

arguments
    doc (1,1) matlab.io.xml.dom.Document
    s (1,1) struct
    options.Interpreter (1,1) string {mustBeMember( ...
        options.Interpreter, ["latex", "none"])} = "none"
end

docmaker.githubpost( doc, s, "Interpreter", options.Interpreter )

end % cmarkpost
