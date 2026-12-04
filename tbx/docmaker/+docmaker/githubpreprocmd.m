function [md, c] = githubpreprocmd( md )
%githubpreprocmd - Protect escaped dollar signs in Markdown
%   MD = GITHUBPREPROCMD(MD) replaces each escaped dollar sign with a
%   temporary token.
%
%   [MD,C] = GITHUBPREPROCMD(...) also returns metadata describing the
%   replacements.
%
%   C.escapedDollarToken is the collision-free token.
%   C.escapedDollarCount is the number of escaped dollar signs replaced.
%   When no replacements are made, the token is "" and the count is 0.
%
%   See also apimd2html, md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

c.escapedDollarToken = "";
c.escapedDollarCount = count( md, "\$" );

if c.escapedDollarCount == 0
    return
end

token = "DOCMAKER_ESCAPED_DOLLAR";
while contains( md, token )
    token = token + "X";
end

md = replace( md, "\$", token );
c.escapedDollarToken = token;

end % githubpreprocmd
