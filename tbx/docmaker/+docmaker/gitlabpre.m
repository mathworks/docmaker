function [md, s] = gitlabpre( md, options )
%docmaker.gitlabpre  Preprocess Markdown for GitLab Markdown API
%
%   pmd = docmaker.gitlabpre(md) returns Markdown md unchanged. In the
%   default "off" mode, it warns if md contains unescaped dollar signs
%   because GitLab may still recognize math. Escape dollar signs where
%   ordinary Markdown behavior is required.
%
%   pmd = docmaker.gitlabpre(md,...,"MathMode",m) selects the math mode.
%   "plain" protects math recognized by docmaker.findmath with tokens
%   before conversion. "typeset" leaves recognition to GitLab. These modes
%   do not issue the warning. Detection in "off" is lexical, so dollars
%   in code and URLs can also trigger the warning.
%
%   [pmd,s] = docmaker.gitlabpre(...) also returns a token-to-source map
%   for plain mode. Each value preserves the exact original math source,
%   including delimiters and Markdown container prefixes. Pass s to
%   docmaker.gitlabpost to restore the tokens. In other modes, s is empty.
%
%   See also docmaker.findmath, docmaker.gitlabpost, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

s = struct();

if options.MathMode == "plain"
    % Protect source before GitLab can remove delimiters or normalize it.
    [md, s] = docmaker.mathpre( md );
    return
elseif options.MathMode ~= "off"
    return
end

% Find escaped dollars by the parity of their preceding backslash run.
source = char( md );
positions = find( source == '$' );
for ii = 1:numel( positions )
    jj = positions(ii) - 1;
    nBackslashes = 0;
    while jj > 0 && source(jj) == '\'
        nBackslashes = nBackslashes + 1;
        jj = jj - 1;
    end
    if mod( nBackslashes, 2 ) == 0
        warning( "docmaker:UnsupportedOperation", ...
            "GitLab may recognize math despite MathMode=""off"". " + ...
            "Escape dollar signs where ordinary Markdown behavior " + ...
            "is required." )
        return
    end
end

end % gitlabpre
