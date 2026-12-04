function result=tankDirectionSnapshot(result)
% Migrate an old angular snapshot by its actual stored normals, never by
% reinterpreting its angles. New calculations use version 5 directly.
if isempty(result)||result.version==5, return; end
D=zeros(numel(result.curves),3);
for k=1:numel(result.curves), D(k,:)=-result.curves(k).n.'; end
if isempty(D), result=[]; return; end
[~,i]=unique(round(D*1e13),'rows','stable'); i=sort(i);
result.curves=result.curves(i);
D=D(i,:);
for k=1:numel(i), result.curves(k).inertia=D(k,:).'; end
result=rmfield(result,{'alphaDeg','betaDeg'});
result.version=5; result.directions=D; result.completedPairs=size(D,1);
result.totalPairs=size(D,1); result.sampleCount=sum(arrayfun(@(c)numel(c.h),result.curves));
result=tankReframeCalibration(result,result.attitudeAxes);
end
