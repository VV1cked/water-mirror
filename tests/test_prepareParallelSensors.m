function test_prepareParallelSensors
mesh=steppedTankMesh;
starts=[.5 .4 .1; .7 .4 .2];
[xyz,s]=prepareParallelSensors(mesh,[0 0 5],starts,.4);
assert(all([s.valid]) && max(abs(xyz(:,6)-[.5;.6]))<1e-12);
[x,s]=prepareParallelSensors(mesh,[0 0 1],starts,[.2;.3]);
assert(max(abs(x(:,6)-[.3;.5]))<1e-12 && all([s.valid]));
% Collinear starts along the same axis are also allowed.
[x,s]=prepareParallelSensors(mesh,[0 0 1],[.5 .4 .1;.5 .4 .4],[.2;.3]);
assert(all([s.valid]) && isequal(x(:,4:5),x(:,1:2)));
failed=false;
try, prepareParallelSensors(mesh,[0 0 1],[starts;3 .4 .1],.2); catch err
 failed=strcmp(err.identifier,'prepareParallelSensors:InvalidSensor');
end
assert(failed);
failed=false;
try, prepareParallelSensors(mesh,[0 0 0],starts,.2); catch err
 failed=strcmp(err.identifier,'prepareParallelSensors:Direction');
end
assert(failed);
disp('Parallel sensor entry tests passed.');
end
