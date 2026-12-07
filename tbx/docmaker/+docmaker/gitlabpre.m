function [md, s] = gitlabpre( md, options )
%docmaker.gitlabpre  Preprocess Markdown for GitLab Markdown API
%
%   pmd = docmaker.gitlabpre(md) preprocesses Markdown md for GitLab.
%
%   [pmd,s] = docmaker.gitlabpre(md,...,"MathMode",m) also returns
%   state s for restoring the preprocessing after conversion. In "off"
%   mode, dollar signs are replaced with an unused comma or semicolon so
%   GitLab treats their contents as ordinary Markdown. An error is raised
%   if both characters occur in md and md contains dollar signs.
%
%   See also docmaker.apimd2html, docmaker.md2xml

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
end

s.mathDollarPlaceholder = "";

switch options.MathMode
    case "off"
        if ~contains( md, "$" )
            return
        end
    otherwise
        return
end

% Use a one-byte punctuation character that is absent from the source.
candidates = string( {",", ";"} );
for ii = 1:numel( candidates )
    if ~contains( md, candidates(ii) )
        s.mathDollarPlaceholder = candidates(ii);
        break
    end
end

if s.mathDollarPlaceholder == ""
    error( "docmaker:InvalidValue", ...
        "Markdown with dollar signs cannot contain both %s and %s " + ...
        "when Converter is GitLab and MathMode is off.", ...
        candidates(1), candidates(2) )
end

md = replace( md, "$", s.mathDollarPlaceholder );

end % gitlabpre
