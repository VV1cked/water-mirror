function q=tankResponseInfluence(result,nominal,progress)
% Compare all completed directions at a common actual volume grid.
if nargin<3, progress=@(~,~)true; end
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ); L=[sensors.length];
N=result.completedPairs; V=linspace(0,result.capacity,result.nLevels).';
if N*numel(V)*(numel(L)+1)>2000000, error('Too many response samples.'); end
q=struct('volume',V,'directions',result.directions(1:N,:), ...
    'response',nan(numel(V),N,numel(L)+1),'nominal',nominal,'cancelled',false);
for k=1:N
    c=result.curves(k);
    for j=1:numel(V)
        if ~progress((k-1)*numel(V)+j-1,N*numel(V)), q.cancelled=true; return; end
        target=V(j); exact=find(c.volume==target);
        try
        if numel(exact)==1, wet=c.wetLength(exact,:);
        elseif target==0, wet=zeros(size(L));
        elseif target==mesh.capacity, wet=L;
        else
            sol=meshLevel(mesh,c.n,target);
            if ~sol.converged, continue; end
            rr=readTankSensors(sensors,c.n,sol.h,'plane'); wet=[rr.wetLength];
        end
        q.response(j,k,:)=reshape([100*wet./L,100*sum(wet)/sum(L)],1,1,[]);
        catch
            % Unavailable sample remains NaN, never a fabricated response.
        end
    end
end
end
