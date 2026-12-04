function result=tankReframeCalibration(result,axes)
% Updating reference angles never changes inertia directions or sampled data.
[~,axes]=tankAttitudeFrame(axes);
if isempty(result), return; end
result.attitudeAxes=axes;
for k=1:numel(result.curves)
    a=tankInertiaAngles(result.curves(k).inertia,axes);
    result.curves(k).alphaDeg=a(1); result.curves(k).betaDeg=a(2);
end
end
