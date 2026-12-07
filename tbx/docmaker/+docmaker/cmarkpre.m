function [md, s] = cmarkpre( md, options )
%docmaker.cmarkpre  Preprocess Markdown for cmark-gfm
%
%   pmd = docmaker.cmarkpre(md) preprocesses Markdown md.
%
%   pmd = docmaker.cmarkpre(md,...,"MathMode",m) also accepts the
%   math mode selected for conversion. Preprocessing is the same for all
%   modes.
%
%   The HTML produced by cmark-gfm does not distinguish between unescaped
%   and escaped dollar signs. This means that the math renderer, which
%   operates on the HTML, cannot distinguish between a dollar sign intended
%   as a math delimiter and an escaped dollar sign intended as a literal.
%   This function replaces escaped dollar signs with tokens before
%   conversion so that they can be restored afterward.
%
%   [pmd,s] = docmaker.cmarkpre(md) also returns a struct s with the data
%   needed to restore escaped Markdown after conversion. Its
%   escapedDollarToken field contains the token to restore to "\$". When no
%   escaped dollar signs occur, the token is "".
%
%   See also docmaker.githubpre, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

[md, s] = docmaker.githubpre( md, "MathMode", options.MathMode );

end % cmarkpre
