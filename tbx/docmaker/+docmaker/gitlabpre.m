function [md, s] = gitlabpre( md )
%docmaker.gitlabpre  Preprocess Markdown for GitLab Markdown API
%
%   pmd = docmaker.gitlabpre(md) returns Markdown md unchanged.
%
%   [pmd,s] = docmaker.gitlabpre(md) also returns a struct s with no
%   fields, since no preprocessing is required.
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
end

s = struct();

end % gitlabpre
