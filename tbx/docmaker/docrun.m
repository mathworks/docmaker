function varargout = docrun( html, options )
%docrun  Run MATLAB code in HTML documents and insert output
%
%   docrun(html) runs MATLAB code blocks in the HTML document(s) html and
%   inserts the textual and graphical output. Specify html as one or more
%   strings containing absolute or relative paths, which may include
%   wildcards.
%
%   Multiple documents can also be specified as docrun(html1,html2,...).
%
%   Textual output is text written to the command window. Graphical output
%   is new figures or changes to existing figures.
%
%   docrun runs arbitrary MATLAB code blocks in HTML documents. This is a
%   potential vector for malicious attacks. Only run code from people or
%   organizations you trust.
%
%   To display a code block without executing it, add trailing whitespace
%   to the last line of the block.
%
%   docrun(...,"Level",n) sets the batching level n. With level 0
%   (default), all MATLAB code blocks in a document are run in a single
%   batch, with workspace data and figures carried over from one block to
%   the next. With levels 1 through 6, a new heading at that level triggers
%   a new batch with a fresh workspace, and figures from the previous batch
%   closed. Level 7 is a special mode where each MATLAB code block runs
%   as a separate batch.
%
%   docrun(...,"FigureSize",s) sets the default figure size s, in default
%   figure Units.
%
%   docrun(...,"Theme",t) sets the figure theme t. The default, "none",
%   captures each figure with its existing theme. Use "light" or "dark"
%   for a fixed theme, "auto" for a responsive theme, or a scalar
%   GraphicsTheme object to specify a theme directly.
%
%   html = docrun(...) returns the absolute paths to the HTML document(s)
%   modified.
%
%   See also: docconvert, docindex, docdelete

%   Copyright 2024-2026 The MathWorks, Inc.

arguments ( Repeating )
    html (1,:) string
end

arguments
    options.Level (1,1) double {mustBeInteger,mustBeInRange(options.Level,0,7)} = 0 %#ok<MUSTINRANGE>
    options.Theme {docmaker.mustBeTheme(options.Theme)} = "none"
    options.FigureSize (1,2) double {mustBePositive,mustBeReal,mustBeFinite} = ...
        docmaker.getDefaultFigureSize()
end

% Check documents
tHtml = docmaker.dir( html{:} );
assert( all( lower( tHtml.extension ) == ".html" & ~tHtml.isdir ), ...
    "docmaker:InvalidValue", ...
    "HTML documents must all be .html files." )
fHtml = tHtml.file;

% Handle degenerate case
if height( tHtml ) == 0
    if nargout > 0
        varargout = {fHtml};
    end
    return
end

% Normalize theme
if ischar( options.Theme ), options.Theme = string( options.Theme ); end

% Set default figure size, temporarily
oldWindowStyle = get( 0, "DefaultFigureWindowStyle" ); % old default
oldPosition = get( 0, "DefaultFigurePosition" ); % old default
screenSize = get( 0, "ScreenSize" ); % primary
newPosition = [screenSize(1:2) + (screenSize(3:4)-options.FigureSize)/2, ...
    options.FigureSize]; % centered
set( 0, "DefaultFigureWindowStyle", "normal", ...
    "DefaultFigurePosition", newPosition ) % override
undo = onCleanup( @()set( 0, "DefaultFigureWindowStyle", oldWindowStyle, ...
    "DefaultFigurePosition", oldPosition ) ); % revert

% Run
for ii = 1:numel( fHtml ) % loop over files
    run( fHtml(ii), options.Theme, options.Level )
    fprintf( 1, "[%s] %s\n", char( 9889 ), fHtml(ii) );
end

% Return output
if nargout > 0
    varargout{1} = fHtml;
end

end % docrun

function run( html, theme, batchLevel )
%run  Run MATLAB code in an HTML document and insert output
%
%   run(html,th,b) runs MATLAB code blocks in the HTML document html with
%   theme th and batching level b, and inserts the textual and graphical
%   output.

% Read from file
parser = matlab.io.xml.dom.Parser();
parser.Configuration.AllowDoctype = true;
doc = parser.parseFile( html );

% Find all headings and divs
nHeadings = 6; % # HTML heading levels
allHeadings = cell( nHeadings, 1 ); % preallocate
for ii = 1:nHeadings
    allHeadings{ii} = docmaker.list2array( doc.getElementsByTagName( "h"+ii ) );
end
allDivs = docmaker.list2array( doc.getElementsByTagName( "div" ) );

% Initialize
from = doc.getDocumentElement();
fromLevel = 0;
w = docmaker.Workspace();
oldFigures = docmaker.figures();

while true

    % Find divs before next heading
    to = getNextHeading( from, allHeadings );
    if isempty( to )
        toLevel = 0;
        divs = allDivs(isAfter( allDivs, from ));
    else
        toLevel = sscanf( to.TagName, "h%d" );
        divs = allDivs(isAfter( allDivs, from ) & isAfter( to, allDivs ));
    end

    % Run source divs, remove old output divs
    for ii = 1:numel( divs )
        div = divs( ii );
        if div.hasAttribute( "class" ) && contains( ... % MATLAB input
                div.getAttribute( "class" ), "highlight-source-matlab" )
            runDiv( div, theme, w ) % zap
            if batchLevel == 7, reset(), end
        elseif div.hasAttribute( "class" ) && contains( ... % MATLAB output
                div.getAttribute( "class" ), "highlight-output-matlab" )
            div.getParentNode().removeChild( div ); % remove
        end
    end

    % Advance, resetting workspace and figures if necessary
    if toLevel == 0
        % Last batch
        reset()
        break
    elseif batchLevel == 0
        % Use one batch for the entire document
    elseif fromLevel < batchLevel && toLevel < batchLevel
        % Stay above the batch level
    elseif fromLevel >= batchLevel && toLevel > batchLevel
        % Stay within the batch's subsections
    else
        reset()
    end
    from = to;
    fromLevel = toLevel;

end % while

% Write to file
writer = matlab.io.xml.dom.DOMWriter();
writer.Configuration.XMLDeclaration = false;
writer.Configuration.FormatPrettyPrint = false;
writer.writeToFile( doc, html, "utf-8" );

    function reset()
    %reset  Reset workspace and figures for next batch

        w = docmaker.Workspace();
        delete( setdiff( docmaker.figures(), oldFigures ) )

    end % reset

end % run

function runDiv( div, theme, w )
%runDiv  Run MATLAB code from a div and insert output
%
%   runDiv(d,tf,w) runs the MATLAB code from the div d with the theme tf
%   in the workspace w, and inserts the output between d and its next
%   sibling.

% Get related helper elements
doc = div.getOwnerDocument(); % for node creation
next = div.getNextSibling(); % for result insertion

% Extract code
inDiv = div;
pres = div.getElementsByTagName( "pre" );
inString = strings( pres.Length, 1 );
for ii = 1:pres.Length
    inString(ii) = pres.node( ii ).TextContent;
end
inString = strjoin( inString, newline() );

% Ignore code blocks ending with whitespace
if endsWith( inString, whitespacePattern() ), return, end

% Capture initial figures and their 'prints
oldFigures = docmaker.figures();
oldPrints = arrayfun( @docmaker.capture, oldFigures, "UniformOutput", false );

% Evaluate expression and capture output
try
    outString = string( evalinc( w, inString ) );
    ok = true; % ok
catch e
    warning( "docmaker:OperationFailed", "%s", e.message ) % rethrow as warning
    outString = e.message;
    ok = false; % error
end

% Capture final figures and their 'prints
newFigures = docmaker.figures();
newPrints = arrayfun( @docmaker.capture, newFigures, "UniformOutput", false );

% Return new and modified figures
wasPrints = cell( size( newPrints ) ); % preallocate
[tf, loc] = ismember( oldFigures, newFigures ); % match
wasPrints(loc(tf)) = oldPrints(tf); % corresponding
outFigures = newFigures(~cellfun( @isequal, newPrints, wasPrints )); % select
outFigures = outFigures(:); % return column vector

% Add text output
if strlength( outString ) > 0

    % Strip out markup commonly found in MATLAB output
    outString = erase( outString, ...
        wildcardPattern(1) + characterListPattern(char(8)) ); % backspaces
    outString = removePattern( outString, ...
        "<a href=""" + wildcardPattern + """>", "</a>" ); % links
    outString = removePattern( outString, ...
        "<strong>", "</strong>" ); % strongs

    % Create HTML elements div, pre, text
    outDiv = doc.createElement( "div" );
    outDiv.setAttribute( "class", "highlight highlight-output-matlab" );
    outPre = doc.createElement( "pre" );
    outPre.setAttribute( "style", "background-color:var(--bgColor-default);" );
    if ~ok % error, style text color
        outPre.setAttribute( "style", outPre.getAttribute( "style" ) + ...
            " color:var(--fgColor-danger);" );
    end
    outDiv.appendChild( outPre );
    outText = doc.createTextNode( outString );
    outPre.appendChild( outText );

    % Add output to document
    if isempty( next )
        inDiv.getParentNode().appendChild( outDiv ); % end
    else
        inDiv.getParentNode().insertBefore( outDiv, next );
    end

end

% Add figure output
for jj = 1:numel( outFigures )

    outFigure = outFigures(jj);

    % Create HTML elements div, img
    outDiv = doc.createElement( "div" );
    outDiv.setAttribute( "class", "highlight highlight-output-matlab" );
    if ~isprop( outFigure, "Theme" ) || isequal( theme, "none" )
        outImg = createSimpleImage( doc, outFigure );
    elseif isequal( theme, "auto" )
        outImg = createResponsiveImage( doc, outFigure );
    else
        outImg = createThemedImage( doc, outFigure, theme );
    end
    outDiv.appendChild( outImg );

    % Add output to document
    if isempty( next )
        inDiv.getParentNode().appendChild( outDiv ); % end
    else
        inDiv.getParentNode().insertBefore( outDiv, next );
    end

end

end % runDiv

function nextHeading = getNextHeading( e, allHeadings )
%getNextHeading  Get next heading
%
%   h = getNextHeading(e,ah) returns the next heading h from among all
%   headings ah after the element e.

nextHeading = [];
for ii = 1:numel( allHeadings )
    thisHeadings = allHeadings{ii};
    for jj = 1:numel( thisHeadings )
        thisHeading = thisHeadings(jj);
        if isAfter( thisHeading, e ) && ( isequal( nextHeading, [] ) || ...
                isAfter( nextHeading, thisHeading ) )
            nextHeading = thisHeading;
            break
        end
    end
end

end % getNextHeading

function tf = isAfter( a, b )
%isAfter  True if an element is after another
%
%   tf = isAfter(a,b) is true if a is after b, and false otherwise.
%
%   https://www.w3schools.com/jsref/met_node_comparedocumentposition.asp

% Check inputs and perform scalar expansion
if isscalar( a ) && ~isscalar( b )
    a = repmat( a, size( b ) );
elseif ~isscalar( a ) && isscalar( b )
    b = repmat( b, size( a ) );
else
    assert( isequal( size( a ), size( b ) ), "docmaker:InvalidValue", ...
        "Cannot compare element arrays of different sizes." )
end

% Compare each element in turn
tf = true( size( a ) ); % preallocate
for ii = 1:numel( a )
    c = uint8( compareDocumentPosition( b(ii), a(ii) ) );
    tf(ii) = bitget( c, 1 ) == false && bitget( c, 3 ) == true;
end

end % isAfter

function s = removePattern( s, o, c )
%removePattern  Remove opening and closing patterns
%
%   s = removePattern(s,o,c) removes the opening pattern o and the closing
%   pattern from the string s, leaving the content between intact.
%
%   This function can be used to strip tags from strings. For example,
%   removePattern("This is <em>not</em> a drill!","<em>","</em>") returns
%   "This is not a drill!".

while true
    li = extractBetween( s, o, c, "Boundaries", "inclusive" ); % find
    if isempty( li )
        break % no matches, break
    end
    li = li(1); % first
    po = strfind( s, li ); % find
    po = po(1); % first
    t = extractBetween( li, o, c, "Boundaries", "exclusive" ); % text
    s = replaceBetween( s, po, po + strlength( li ) - 1, t ); % strip
end
s = strtrim( s ); % tidy

end % removePattern

function img = createSimpleImage( doc, fig )
%createSimpleImage  Create as is image from figure
%
%   e = createSimpleImage(doc,f) creates an image element from the figure f
%   in the document doc.

data = docmaker.encode( fig );
img = doc.createElement( "img" );
img.setAttribute( "src", "data:image/png;base64," + data );
position = hgconvertunits( fig, fig.Position, ...
    fig.Units, "pixels", groot() ); % pixels
img.setAttribute( "style", "width: " + position(3) + ...
    "px; height: auto" ); % apply display scaling

end % createSimpleImage

function img = createThemedImage( doc, fig, newTheme  )
%createThemedImage  Create themed image from figure
%
%   e = createThemedImage(doc,f,t) creates an image element from the figure
%   f with the theme t in the document doc.

oldTheme = fig.Theme;
undo = onCleanup( @()set( fig, "Theme", oldTheme ) );
fig.Theme = newTheme;
data = docmaker.encode( fig );
img = doc.createElement( "img" );
img.setAttribute( "src", "data:image/png;base64," + data );
position = hgconvertunits( fig, fig.Position, ...
    fig.Units, "pixels", groot() ); % pixels
img.setAttribute( "style", "width: " + position(3) + ...
    "px; height: auto" ); % apply display scaling

end % createThemedImage

function picture = createResponsiveImage( doc, fig )
%createResponsiveImage  Create responsive image from figure
%
%   picture = createResponsiveImage(doc,f) creates a responsive picture
%   element from the figure f in the document doc.

oldTheme = fig.Theme;
undo = onCleanup( @()set( fig, "Theme", oldTheme ) );
fig.Theme = "light";
lightData = docmaker.encode( fig );
fig.Theme = "dark";
darkData = docmaker.encode( fig );
picture = doc.createElement( "picture" );
lightSrc = doc.createElement( "source" );
lightSrc.setAttribute( "media", "(prefers-color-scheme: light)" );
lightSrc.setAttribute( "srcset", "data:image/png;base64," + lightData );
picture.appendChild( lightSrc );
darkSrc = doc.createElement( "source" );
darkSrc.setAttribute( "media", "(prefers-color-scheme: dark)" );
darkSrc.setAttribute( "srcset", "data:image/png;base64," + darkData );
picture.appendChild( darkSrc );
img = doc.createElement( "img" );
img.setAttribute( "src", "data:image/png;base64," + lightData );
position = hgconvertunits( fig, fig.Position, fig.Units, "pixels", groot() ); % pixels
img.setAttribute( "style", "width: " + position(3) + ...
    "px; height: auto" ); % apply display scaling
picture.appendChild( img );

end % createResponsiveImage
