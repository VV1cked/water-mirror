function name=tankWorkspaceName(metric,component,ids,scope,format)
% Default export variable name. Use stable sensor IDs, not row positions.
ns=numel(ids);
switch metric
    case 1
        name='sensorResponse';
        if component==ns+1, name='totalResponse';
        else, name=sensorSuffix(name,component); end
    case 2, name=sensorSuffix('sensorWetLength',component);
    case 3, name='mirrorHeight';
    case 4, name=sensorSuffix('sensorSensitivity',component);
    case 5, name='activeSensorCount';
    case 6, name=sensorSuffix('sensorSensitivityLeft',component);
    case 7, name=sensorSuffix('sensorSensitivityRight',component);
    case 8, name=coordinateSuffix('massCenter',component);
    case 9, name='massCenterTrajectory';
    case 10, name='blindZones';
    case 11, name='blindFraction';
    case 12, name=coordinateSuffix('massCenterDisplacement',component);
    case 13, name='massCenterDistance';
    case 14, name='mirrorArea';
    case {16,19,20}
        bases={'responseFamily','responseEnvelope','responseDeviation'};
        codes=[16 19 20]; name=bases{codes==metric};
        if component==0||component==ns+1, name=[name '_Total'];
        else, name=sensorSuffix(name,component); end
    case 17, name='calibrationCurve';
    case 18, name='totalSensitivity';
    otherwise, error('tankWorkspaceName:Metric','Unknown export characteristic.');
end
if strcmp(scope,'Current slice'), name=[name 'Slice'];
elseif ~strcmp(scope,'Full domain'), error('tankWorkspaceName:Scope','Unknown export scope.'); end
if strcmp(format,'Table'), name=[name 'Table'];
elseif ~strcmp(format,'Function'), error('tankWorkspaceName:Format','Unknown export format.'); end
if ~isvarname(name), error('tankWorkspaceName:Name','Invalid generated variable name.'); end

function s=sensorSuffix(s,k)
    if k==0, return; end
    if k<1||k>ns||k~=fix(k), error('Invalid sensor selection.'); end
    s=[s sprintf('_S%.0f',ids(k))];
end
function s=coordinateSuffix(s,k)
    if k==0, return; end
    axes='XYZ';
    if k<1||k>3||k~=fix(k), error('Invalid component selection.'); end
    s=[s '_' axes(k)];
end
end
