function label = calibrationSensitivityStatus(code)
% Stable text for presentation and CSV metadata (no commas).
switch code
    case 0, label='defined';
    case 1, label='N/A: empty/full';
    case 2, label='N/A: zero area';
    case 3, label='N/A: sensor transition';
    otherwise, error('calibrationSensitivityStatus:Code','Unknown sensitivity status.');
end
end
