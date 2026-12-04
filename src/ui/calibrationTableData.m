function [columns,data] = calibrationTableData(c,capacity,ids,unitMode)
% Primary derivative and its one-sided limits; explicit absent sides.
if nargin<4, unitMode=1; end
u=tankDisplayUnits(unitMode);
ns=numel(ids); x=100*c.volume/capacity;
columns={['h, ' u.lengthName],['V, ' u.volumeName],'Fill, %',['Area, ' u.areaName],'Active (finite)'};
data=num2cell([c.h*u.length,c.volume*u.volume,x,c.area*u.area,c.activeCount]);
for k=1:ns
    columns{end+1}=sprintf('S%d wet %%',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d wet %s',ids(k),u.lengthName); %#ok<AGROW>
    columns{end+1}=sprintf('S%d dL/dV, %s',ids(k),u.sensitivityName); %#ok<AGROW>
    columns{end+1}=sprintf('S%d left, %s',ids(k),u.sensitivityName); %#ok<AGROW>
    columns{end+1}=sprintf('S%d right, %s',ids(k),u.sensitivityName); %#ok<AGROW>
    data=[data,num2cell(100*c.wetFraction(:,k)),num2cell(c.wetLength(:,k)*u.length), ...
        formatLimit(c.sensitivity(:,k)*u.sensitivity),formatLimit(c.sensitivityLeft(:,k)*u.sensitivity), ...
        formatLimit(c.sensitivityRight(:,k)*u.sensitivity)]; %#ok<AGROW>
end
columns=[columns,{['Gx, ' u.lengthName],['Gy, ' u.lengthName],['Gz, ' u.lengthName]}];
G=num2cell(c.massCenter*u.length);
for j=find(c.volume==0).', G(j,:)={'N/A: empty','N/A: empty','N/A: empty'}; end
data=[data,G];
end
function values=formatLimit(x)
values=num2cell(x);
for j=find(isnan(x)).', values{j}='N/A: outside V range'; end
for j=find(isinf(x)).'
    if x(j)>0, values{j}='+Inf (limit)'; else, values{j}='-Inf (limit)'; end
end
end
