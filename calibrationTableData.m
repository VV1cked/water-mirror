function [columns,data] = calibrationTableData(c,capacity,ids)
% Primary derivative and its one-sided limits; explicit absent sides.
ns=numel(ids); x=100*c.volume/capacity;
columns={'h, m','V, m^3','Fill, %','Area, m^2','Active (finite)'};
data=num2cell([c.h,c.volume,x,c.area,c.activeCount]);
for k=1:ns
    columns{end+1}=sprintf('S%d wet %%',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d wet m',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d dL/dV',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d left limit',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d right limit',ids(k)); %#ok<AGROW>
    data=[data,num2cell(100*c.wetFraction(:,k)),num2cell(c.wetLength(:,k)), ...
        formatLimit(c.sensitivity(:,k)),formatLimit(c.sensitivityLeft(:,k)), ...
        formatLimit(c.sensitivityRight(:,k))]; %#ok<AGROW>
end
columns=[columns,{'Gx, m','Gy, m','Gz, m'}];
G=num2cell(c.massCenter);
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
