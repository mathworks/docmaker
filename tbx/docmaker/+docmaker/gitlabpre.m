function [md, s] = gitlabpre( md, options )
%docmaker.gitlabpre  Preprocess Markdown for GitLab Markdown API
%
%   pmd = docmaker.gitlabpre(md) returns Markdown md unchanged. In the
%   default "off" mode, it warns if md contains unescaped dollar signs
%   because GitLab may still recognize math. Escape dollar signs where
%   ordinary Markdown behavior is required.
%
%   pmd = docmaker.gitlabpre(md,...,"MathMode",m) selects the math mode.
%   "plain" and "typeset" do not issue this warning. Detection in "off"
%   is lexical, so dollars in code and URLs can also trigger the warning.
%
%   [pmd,s] = docmaker.gitlabpre(...) also returns an empty state struct
%   s for the hosted-converter preprocessing interface.
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

s = struct();

if options.MathMode ~= "off"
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
        warning( "docmaker:gitlabpre:MathRecognitionEnabled", ...
            "GitLab may recognize math despite MathMode=""off"". " + ...
            "Escape dollar signs where ordinary Markdown behavior " + ...
            "is required." )
        return
    end
end

end % gitlabpre
