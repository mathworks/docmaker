function [md, s] = githubpre( md, options )
%docmaker.githubpre  Preprocess Markdown for GitHub Markdown API
%
%   pmd = docmaker.githubpre(md) preprocesses Markdown md.
%
%   pmd = docmaker.githubpre(md,...,"MathMode",m) also accepts the
%   math mode selected for conversion. Preprocessing is the same for all
%   modes.
%
%   The HTML returned by the GitHub Markdown API does not distinguish
%   between unescaped and escaped dollar signs. This means that the math
%   renderer, which operates on the HTML, cannot distinguish between a
%   dollar sign intended as a math delimiter and an escaped dollar sign
%   intended as a literal. This function replaces escaped dollar signs with
%   tokens before conversion so that they can be restored afterward.
%
%   [pmd,s] = docmaker.githubpre(md) also returns a struct s with the data
%   needed to restore escaped Markdown after conversion. Its
%   escapedDollarToken field contains the token to restore to "\$". When no
%   escaped dollar signs occur, the token is "".
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off" %#ok<INUSA>
end

% Count escaped dollar signs
c = count( md, "\$" );

% Return early if there are no escaped dollar signs
if c == 0
    s.escapedDollarToken = "";
    s.escapedDollarCount = 0;
    return
end

% Choose a token that does not occur in the input
t = "DOCMAKER_ESCAPED_DOLLAR";
while contains( md, t )
    t = t + "X";
end

% Replace escaped dollar signs with the token
md = replace( md, "\$", t );

% Return
s.escapedDollarToken = t;
s.escapedDollarCount = c;

end % githubpre
