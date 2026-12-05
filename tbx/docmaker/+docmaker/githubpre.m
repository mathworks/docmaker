function [md, s] = githubpre( md )
%docmaker.githubpre  Preprocess Markdown for GitHub Markdown API
%
%   md2 = docmaker.githubpre(md) preprocesses Markdown md.
%
%   The HTML returned by the GitHub Markdown API does not distinguish
%   between unescaped and escaped dollar signs. This means that the math
%   renderer, which operates on the HTML, cannot distinguish between a
%   dollar sign intended as a math delimiter and an escaped dollar sign
%   intended as a literal. This function replaces escaped dollar signs with
%   tokens before conversion so that they can be restored afterward.
%
%   [md2,s] = docmaker.githubpre(md) also returns a structure s describing
%   the replacements made during preprocessing. The structure s has fields
%   escapedDollarToken, the token to restore to "\$" after conversion, and
%   escapedDollarCount, the number of escaped dollar signs replaced.
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

% Count
c = count( md, "\$" );

% Token
t = "DOCMAKER_ESCAPED_DOLLAR";
while contains( md, t )
    t = t + "X";
end

% Replace
md = replace( md, "\$", t );

% Return
s.escapedDollarToken = t;
s.escapedDollarCount = c;

end % githubpre
