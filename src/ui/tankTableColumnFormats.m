function formats=tankTableColumnFormats(data)
% Numeric formats must not coerce status strings or mixed limit annotations.
% An empty format lets MATLAB/Octave render each cell by its actual type.
formats=cell(1,size(data,2));
for k=1:size(data,2)
    if iscell(data)
        column=data(:,k);
        numeric=~isempty(column)&&all(cellfun(@(v)isnumeric(v)&&isscalar(v),column));
    else
        numeric=isnumeric(data);
    end
    if numeric, formats{k}='long g'; else, formats{k}=[]; end
end
end
