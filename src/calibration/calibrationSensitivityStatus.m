function label = calibrationSensitivityStatus(code)
% Version 3: identify which admissible side defines primary sensitivity.
switch code
    case 0, label='right limit';
    case 1, label='left limit';
    otherwise, error('calibrationSensitivityStatus:Code','Unknown sensitivity status.');
end
end
