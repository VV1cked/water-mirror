function test_tankDataTable
% Export concatenation preserves column types, empty rows and metadata.
A=tankDataTable([1;2],[true;false],'VariableNames',{'Value','Included'});
B=tankDataTable(3,true,'VariableNames',{'Value','Included'});
T=tankJoinTables(A,B,1);
assert(isequal(T.Value,[1;2;3])&&islogical(T.Included));
C=tankArrayTable([4 5;6 7;8 9],'VariableNames',{'Ix','Iy'});
T=tankJoinTables(C,T,2);
assert(isequal(T.Properties.VariableNames,{'Ix','Iy','Value','Included'}));
assert(isequal(T.Iy,[5;7;9]));
E=tankArrayTable(zeros(0,2),'VariableNames',{'Ix','Iy'});
assert(isempty(E.Ix)&&isempty(E.Iy));
assert(isequal(tankJoinTables([],E,1),E));
if exist('OCTAVE_VERSION','builtin')
    assert(isstruct(T)&&isscalar(T));
else
    assert(istable(T)&&height(T)==3);
end
disp('Named-column export tests passed.');
end
