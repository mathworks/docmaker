function doc = md2xml( md, options )
%docmaker.md2xml  Convert Markdown to XML
%
%   doc = docmaker.md2xml(md) converts Markdown md using the cmark-gfm MEX.
%   This is the default and runs offline.
%
%   doc = docmaker.md2xml(md,...,"MathMode",m) selects how mathematical
%   expressions in Markdown are handled. "off" (default) treats them as
%   ordinary Markdown. "plain" recognizes math and preserves its source for
%   display as text without typesetting. "typeset" recognizes math
%   and emits structured spans for KaTeX to typeset downstream.
%
%   doc = docmaker.md2xml(md,...,"Converter",c) selects the Markdown
%   converter. Available converters are "cmark" (default), "github", and
%   "gitlab". GitHub and GitLab conversion send Markdown to their APIs and
%   require network access.
%
%   Converter "github" uses GitHub Markdown API. The hostname defaults to
%   "api.github.com"; set DOCMAKER_GITHUB_HOSTNAME to override it. The
%   token DOCMAKER_GITHUB_TOKEN is optional.
%
%   Converter "gitlab" uses GitLab Markdown API. The hostname defaults to
%   "gitlab.com"; set DOCMAKER_GITLAB_HOSTNAME to override it. The token
%   DOCMAKER_GITLAB_TOKEN is required. GitLab's math recognition remains
%   active in "off" mode; unescaped dollar signs trigger a warning.
%   Escape dollar signs where ordinary Markdown behavior is required.
%
%   See also: docconvert, docmaker.apimd2html

%   Copyright 2026 The MathWorks, Inc.

arguments
    md (1,1) string
    options.MathMode (1,1) string {mustBeMember( ...
        options.MathMode, ["off", "plain", "typeset"])} = "off"
    options.Converter (1,1) string {mustBeMember( ...
        options.Converter, ["cmark", "github", "gitlab"])} = "cmark"
end

% Check for unescaped dollars for GitLab MathMode "off"
if options.Converter == "gitlab" && options.MathMode == "off"
    if docmaker.hasunescapeddollar( md )
        warning( "docmaker:UnsupportedOperation", ...
            "GitLab may recognize math despite MathMode=""off"". " + ...
            "Escape dollar signs where ordinary Markdown behavior " + ...
            "is required." )
    end
end

% Need math protection for some GitHub and GitLab MathModes
protectMath = ...
    (options.Converter == "github" && options.MathMode ~= "off") || ...
    (options.Converter == "gitlab" && options.MathMode == "plain");

% Protect math
if protectMath
    [md, token, source, content, mathType] = docmaker.mathpre( md );
end

% Convert Markdown to HTML
switch options.Converter
    case "cmark"
        [md, anchorToken, anchorSource] = docmaker.matlabanchorpre( md );
        % Check for a MEX binary built for this platform.
        mex = fullfile( fileparts( mfilename( "fullpath" ) ), ...
            "cmarkmd2html." + mexext() );
        if ~isfile( mex )
            error( "docmaker:NotFound", ...
                "cmark-gfm converter not found: %s " + newline + ...
                "Run `buildtool mex` to build from source for this platform", ...
                mex )
        end
        mathModes = struct( "off", 0, "plain", 1, "typeset", 3 );
        html = string( docmaker.cmarkmd2html( ...
            md, mathModes.(options.MathMode) ) );
    case {"github", "gitlab"}
        html = docmaker.apimd2html( md, options.Converter );
end

% Convert HTML to XML
doc = docmaker.html2xml( html );

% Fix XML
switch options.Converter
    case "cmark"
        docmaker.cmarkpost( doc, "MathMode", options.MathMode )
        docmaker.matlabanchorpost( doc, anchorToken, anchorSource )
    case "github"
        % GitHub code blocks already use the required conventions.
    case "gitlab"
        docmaker.gitlabpost( doc, "MathMode", options.MathMode )
end

% Restore math
if protectMath
    docmaker.mathpost( doc, token, source, content, mathType, ...
        "MathMode", options.MathMode )
end

end % md2xml
