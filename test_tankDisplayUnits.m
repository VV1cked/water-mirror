function test_tankDisplayUnits
a=tankDisplayUnits(1); b=tankDisplayUnits(4);
assert(a.length==1&&a.volume==1&&a.area==1&&a.sensitivity==1);
assert(b.length==1000&&b.volume==1000&&b.area==1e6&&b.sensitivity==1);
assert(tankDisplayUnitsValue(2)==.001&&tankDisplayUnitsValue(3)==1000);
c=struct('h',[0;.5;1],'volume',[0;.5;1],'area',[0;1;0],'activeCount',[1;1;1], ...
 'wetLength',[0;.5;1],'wetFraction',[0;.5;1],'sensitivity',[1;1;1], ...
 'sensitivityLeft',[NaN;1;1],'sensitivityRight',[1;1;NaN], ...
 'massCenter',[NaN NaN NaN;.5 .5 .25;.5 .5 .5]);
[cols,data]=calibrationTableData(c,1,1,4);
assert(strcmp(cols{1},'h, mm')&&strcmp(cols{2},'V, L'));
assert(data{2,1}==500&&data{2,2}==500&&data{2,4}==1e6&&data{2,7}==500);
assert(data{2,8}==1&&data{2,13}==250);
assert(strcmp(data{1,9},'N/A: outside V range'));
disp('Display unit tests passed.');
end
function x=tankDisplayUnitsValue(k)
u=tankDisplayUnits(k); x=u.sensitivity;
end
