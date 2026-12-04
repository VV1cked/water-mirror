function [columns,data] = calibrationTableData(c,capacity,ids)
% Keep numerical values numerical; explain undefined optional quantities.
% The raw curve retains NaNs for numerical consumers and plots.
ns=numel(ids); x=100*c.volume/capacity;
columns={'h, m','V, m^3','Fill, %','Area, m^2','Active (finite)'};
data=num2cell([c.h,c.volume,x,c.area,c.activeCount]);
for j=find(isnan(c.area)).'
    data{j,4}='N/A: empty/full';
end
for k=1:ns
    columns{end+1}=sprintf('S%d wet %%',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d wet m',ids(k)); %#ok<AGROW>
    columns{end+1}=sprintf('S%d dL/dV',ids(k)); %#ok<AGROW>
    values=num2cell(c.sensitivity(:,k));
    for j=find(c.sensitivityState(:,k)~=0).'
        values{j}=calibrationSensitivityStatus(c.sensitivityState(j,k));
    end
    data=[data,num2cell(100*c.wetFraction(:,k)),num2cell(c.wetLength(:,k)),values]; %#ok<AGROW>
end
end
