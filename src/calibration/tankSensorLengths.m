function L=tankSensorLengths(result)
L=sqrt(sum((result.sensorXYZ(:,4:6)-result.sensorXYZ(:,1:3)).^2,2)).';
if any(~isfinite(L)|L<=0)||isempty(L), error('Invalid sensor lengths.'); end
end
