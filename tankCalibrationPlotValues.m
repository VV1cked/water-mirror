function [z,names,label]=tankCalibrationPlotValues(q,metric,ids,unitMode,L)
% Same scalar characteristics as the single-volume-axis view.
u=tankDisplayUnits(unitMode);
if nargin<5, L=[]; end
names={}; label='';
switch metric
 case 1, z=100*q.wetFraction; label='Wet, %';
 case 2, z=q.wetLength*u.length; label=['Wet length, ' u.lengthName];
 case 3, z=q.h*u.length; label=['h, ' u.lengthName];
 case 4, z=q.sensitivity*u.sensitivity; label=['dL/dV, ' u.sensitivityName];
 case 5, z=q.activeCount; label='Active sensors';
 case 6, z=q.sensitivityLeft*u.sensitivity; label=['Left dL/dV, ' u.sensitivityName];
 case 7, z=q.sensitivityRight*u.sensitivity; label=['Right dL/dV, ' u.sensitivityName];
 case 8, z=q.massCenter*u.length; names={'Gx','Gy','Gz'}; label=['Mass center, ' u.lengthName];
 case 12, z=bsxfun(@minus,q.massCenter,q.fullCenter)*u.length; names={'dGx','dGy','dGz'}; label=['G - G(full), ' u.lengthName];
 case 13, z=sqrt(sum(bsxfun(@minus,q.massCenter,q.fullCenter).^2,2))*u.length; label=['Distance, ' u.lengthName];
 case 18, z=100*sum(q.sensitivity,2)/sum(L)/u.volume; label=['Total dS/dV, %/' u.volumeName];
 case 14, z=q.area*u.area; label=['Mirror area, ' u.areaName];
 otherwise, error('tankCalibrationPlotValues:Metric','Not a scalar field.');
end
if any(metric==[1 2 4 6 7]), names=arrayfun(@(k)sprintf('S%d',k),ids,'UniformOutput',false); end
if metric==1&&~isempty(L)
    z=[z,100*sum(q.wetLength,2)/sum(L)]; names=[names(:).',{'Total'}]; label='Level, %';
end
if isempty(names), names={label}; end
z(~q.valid(:),:)=NaN;
end
