classdef tFunctionSignatures < matlab.unittest.TestCase
    %tFunctionSignatures Tests for MATLAB code completion metadata.
    %
    %   Copyright 2026 The MathWorks, Inc.

    methods ( Test )
        function tValidatesFunctionSignatures( testCase )
            repo = fileparts( fileparts( mfilename( "fullpath" ) ) );
            f = fullfile( repo, "tbx", "docmaker", "resources", ...
                "functionSignatures.json" );
            issues = validateFunctionSignaturesJSON( f );
            testCase.verifyEmpty( issues )
        end % tValidatesFunctionSignatures
    end % methods ( Test )

end % classdef
