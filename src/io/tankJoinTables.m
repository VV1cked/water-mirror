function T=tankJoinTables(A,B,dimension)
% Concatenate the project's named-column exports on either runtime.
if isempty(A), T=B; return; end
if exist('OCTAVE_VERSION','builtin')==0
    T=cat(dimension,A,B); return;
end
T=A; names=B.Properties.VariableNames;
if dimension==1
    assert(isequal(A.Properties.VariableNames,names));
    for k=1:numel(names), f=names{k}; T.(f)=[A.(f);B.(f)]; end
else
    assert(isempty(intersect(A.Properties.VariableNames,names)));
    for k=1:numel(names), f=names{k}; T.(f)=B.(f); end
    T.Properties.VariableNames=[A.Properties.VariableNames,names];
end
end
