function test_tankResponseInfluence
mesh=steppedTankMesh;
xyz=[.5 .4 .1 .5 .4 .8;1.8 .4 .3 1.8 .4 1.1;.2 .4 .5 1 .4 .5];
D=[eye(3);-eye(3);1 2 3;-2 1 -3];
r=calibrateTankDirections(mesh,xyz,(1:3).',D,17);
q=tankResponseInfluence(r,2);
reference=slowResponse(r);
assert(~q.cancelled&&q.nominal==2);
assert(isequal(isnan(q.response),isnan(reference)));
finite=isfinite(reference);
assert(max(abs(q.response(finite)-reference(finite)))<1e-6);
% Every solved height must satisfy the original exact volume tolerance.
for k=1:r.completedPairs
    c=r.curves(k); h=meshLevelGrid(mesh,c.n,q.volume,c.h,c.volume);
    for j=find(isfinite(h)).'
        V=meshVolume(mesh,c.n,h(j)); target=q.volume(j);
        tol=max(64*eps(mesh.capacity),1e-9*min(target,mesh.capacity-target));
        assert(abs(V-target)<=tol+256*eps(mesh.capacity));
    end
end
% Cancel at a sample boundary: only previously committed rows survive.
stopped=tankResponseInfluence(r,1,@(done,total)done<3);
assert(stopped.cancelled);
assert(isequaln(stopped.response(1:3,1,:),q.response(1:3,1,:)));
assert(all(isnan(reshape(stopped.response(4:end,:,:),[],1))));
[~,cancelled]=meshLevelGrid(mesh,r.curves(1).n,q.volume,r.curves(1).h,r.curves(1).volume,@()false);
assert(cancelled);
visits=0; failed=false;
try, tankResponseInfluence(r,1,@failDuringSolve);
catch err, failed=strcmp(err.identifier,'testInfluence:Progress'); end
assert(failed); % Progress errors inside a batch must not become NaN samples.
% Duplicate volume samples at a disconnected-cavity plateau are ambiguous:
% retain the original independent solver's unavailable sample, not a ramp.
P=[0 0 0;1 0 0;1 1 0;0 1 0;0 0 1;1 0 1;1 1 1;0 1 1];
F=[1 4 3 2;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
T=[F(:,[1 2 3]);F(:,[1 3 4])];
separate=prepareTankMesh([P;bsxfun(@plus,P,[0 0 2])],[T;T+8]);
p=calibrateTankDirections(separate,[.5 .5 .1 .5 .5 .9],1,[0 0 -1],7);
qq=tankResponseInfluence(p,1); expected=slowResponse(p);
assert(isequal(isnan(qq.response),isnan(expected)));
finite=isfinite(expected); assert(max(abs(qq.response(finite)-expected(finite)))<1e-6);
assert(all(isnan(reshape(qq.response(4,1,:),[],1))));
% Partial calibrations query completed directions only.
r.completedPairs=2; partial=tankResponseInfluence(r,1);
assert(size(partial.response,2)==2&&size(partial.directions,1)==2);
% Public angular v4 snapshots have no directions field. Preserve their curve
% indices, including repeated physical directions (0 and 360 degrees).
angular=calibrateTank(mesh,xyz,(1:3).',[0 360],0,5);
legacy=tankResponseInfluence(angular,2);
assert(size(legacy.directions,1)==2&&legacy.nominal==2);
assert(max(abs(legacy.directions(1,:)+angular.curves(1).n.'))<1e-14);
assert(max(abs(legacy.directions(2,:)+angular.curves(2).n.'))<1e-14);
assert(angular.version==4&&~isfield(angular,'directions'));
for metric=[1 16 19 20]
    options=struct('pair',2,'influence',legacy);
    T=tankWorkspaceCharacteristic(angular,metric,0,'Full domain','Table',options);
    assert(~isempty(T.V_m3));
    fn=tankWorkspaceCharacteristic(angular,metric,0,'Full domain','Function',options);
    if metric==19, value=fn(.5*mesh.capacity);
    else, value=fn(.5*mesh.capacity,legacy.directions(2,1),legacy.directions(2,2),legacy.directions(2,3)); end
    assert(all(isfinite(value(:))));
end
disp('Influence response, exact volume, plateau and cancellation tests passed.');
function keep=failDuringSolve(done,total)
    if done==1
        visits=visits+1;
        if visits==2, error('testInfluence:Progress','Deliberate callback failure.'); end
    end
    keep=true;
end
end

function response=slowResponse(result)
% Original per-sample public API as an independent behavioral reference.
mesh=prepareTankMesh(result.vertices,result.faces);
s=prepareTankSensors(mesh,result.sensorXYZ); L=[s.length];
V=linspace(0,result.capacity,result.nLevels).';
response=nan(numel(V),result.completedPairs,numel(L)+1);
for k=1:result.completedPairs
    c=result.curves(k);
    for j=1:numel(V)
        exact=find(c.volume==V(j));
        if numel(exact)==1, wet=c.wetLength(exact,:);
        elseif V(j)==0, wet=zeros(size(L));
        elseif V(j)==mesh.capacity, wet=L;
        else
            sol=meshLevel(mesh,c.n,V(j));
            if ~sol.converged, continue; end
            readings=readTankSensors(s,c.n,sol.h,'plane'); wet=[readings.wetLength];
        end
        response(j,k,:)=reshape([100*wet./L,100*sum(wet)/sum(L)],1,1,[]);
    end
end
end
