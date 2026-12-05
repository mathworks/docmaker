function [md, s] = cmarkpre( md )
%docmaker.cmarkpre  Preprocess Markdown for cmark-gfm
%
%   md = docmaker.cmarkpre(md) preprocesses Markdown md.
%
%   The HTML produced by cmark-gfm does not distinguish between unescaped
%   and escaped dollar signs. This means that the math renderer, which
%   operates on the HTML, cannot distinguish between a dollar sign intended
%   as a math delimiter and an escaped dollar sign intended as a literal.
%   This function replaces escaped dollar signs with tokens before
%   conversion so that they can be restored afterward.
%
%   [md,s] = docmaker.cmarkpre(md) also returns a struct s describing the
%   replacements made during preprocessing. s has fields
%   escapedDollarToken, the token to restore to "\$" after conversion, and
%   escapedDollarCount, the number of escaped dollar signs replaced.
%
%   See also docmaker.githubpre, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

[md, s] = docmaker.githubpre( md );

end % cmarkpre
