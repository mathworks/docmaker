function s = encode( fig )
%docmaker.encode  Encode a figure as Base64 PNG
%
%   s = docmaker.encode(f) encodes the figure f to the string s using Base
%   64 encoding.
% 
%   The process consists of 5 steps:
%   1. Capture the image data from the figure
%   2. Write the image data to a temporary file
%   3. Read the file as binary data
%   4. Delete the temporary file
%   5. Encode the binary data
%
%   See also: docmaker.capture

%   Copyright 2024-2026 The MathWorks, Inc.

arguments
    fig (1,1) matlab.ui.Figure
end

% Use PNG file format
format = "png";

% Manage transparency
transparent = isequal( fig.Color, "none" );
if transparent
    c = get( 0, "DefaultFigureColor" );
    fig.Color = c;
    args = {"Transparency", c};
    cu = onCleanup( @()set(fig,"Color","none") );
else
    args = cell( 1, 0 );
end

% Capture
x = docmaker.capture( fig );

% Write to temporary file
filename = tempname() + "." + format; % filename
imwrite( x, filename, format, args{:} )
cu = onCleanup( @()delete( filename ) ); % clean up

% Read from temporary file
f = fopen( filename, "r" ); % open
u = fread( f, "uint8=>uint8" ); % read
fclose( f ); % close

% Encode
s = matlab.net.base64encode( u ); % encode
s = string( s ); % convert

end % encode
