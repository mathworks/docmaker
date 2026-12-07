function doc = md2xml( md, options )
%docmaker.md2xml  Convert Markdown to XML
%
%   doc = docmaker.md2xml(md) converts Markdown md using the cmark-gfm MEX.
%   This is the default and runs offline.
%
%   doc = docmaker.md2xml(md,...,"MathMode",m) selects how mathematical
%   notation is handled. Available modes are "off" (default), "plain", and
%   "typeset". "off" treats the input as ordinary Markdown, "plain"
%   preserves math source without typesetting, and "typeset" renders math
%   in the generated HTML.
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
%   DOCMAKER_GITLAB_TOKEN is required.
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

% Preprocess md
switch options.Converter
    case "cmark"
        [pmd, s] = docmaker.cmarkpre( md, ...
            "MathMode", options.MathMode );
    case "github"
        [pmd, s] = docmaker.githubpre( md, ...
            "MathMode", options.MathMode );
    case "gitlab"
        [pmd, s] = docmaker.gitlabpre( md, ...
            "MathMode", options.MathMode );
end

% Convert Markdown to HTML
switch options.Converter
    case "cmark"
        % Check for a MEX binary built for this platform.
        mex = fullfile( fileparts( mfilename( "fullpath" ) ), ...
            "cmarkmd2html." + mexext() );
        if ~isfile( mex )
            error( "docmaker:NotFound", ...
                "cmark-gfm converter not found: %s " + newline + ...
                "Run `buildtool mex` to build from source for this platform", ...
                mex )
        end
        mathModes = struct( "off", 0, "plain", 1, "typeset", 2 );
        html = string( docmaker.cmarkmd2html( ...
            pmd, mathModes.(options.MathMode) ) );
    case {"github", "gitlab"}
        html = docmaker.apimd2html( pmd, options.Converter );
end

% Convert HTML to XML
doc = docmaker.html2xml( html );

% Fix XML
switch options.Converter
    case "cmark"
        docmaker.cmarkpost( doc, s, "MathMode", options.MathMode )
    case "github"
        docmaker.githubpost( doc, s, "MathMode", options.MathMode )
    case "gitlab"
        docmaker.gitlabpost( doc, s, "MathMode", options.MathMode )
end

end % md2xml
