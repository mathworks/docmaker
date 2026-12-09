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
end

% Check for a MEX binary built for this platform.
mex = fullfile( fileparts( mfilename( "fullpath" ) ), ...
    "cmarkmd2html." + mexext() );
if ~isfile( mex )
    error( "docmaker:NotFound", ...
        "cmark-gfm converter not found: %s " + newline + ...
        "Run `buildtool mex` to build from source for this platform", ...
        mex )
end

% Convert Markdown to HTML
mathModes = struct( "off", 0, "plain", 1, "typeset", 3 );
html = string( docmaker.cmarkmd2html( ...
    md, mathModes.(options.MathMode) ) );

% Convert HTML to XML
doc = docmaker.html2xml( html );

% Fix XML
docmaker.cmarkpost( doc, "MathMode", options.MathMode )

end % md2xml
