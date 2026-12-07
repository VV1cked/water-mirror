function q=tankResponseInfluence(result,nominal,progress)
% Compare all completed directions at a common actual volume grid.
if nargin<3, progress=@(~,~)true; end
mesh=prepareTankMesh(result.vertices,result.faces);
sensors=prepareTankSensors(mesh,result.sensorXYZ); L=[sensors.length];
N=result.completedPairs; V=linspace(0,result.capacity,result.nLevels).';
D=-reshape([result.curves(1:N).n],3,N).'; % v4/v5: preserve curve order and duplicates
if N*numel(V)*(numel(L)+1)>2000000, error('Too many response samples.'); end
q=struct('volume',V,'directions',D, ...
    'response',nan(numel(V),N,numel(L)+1),'nominal',nominal,'cancelled',false);
progressFailure=[];
for k=1:N
    c=result.curves(k);
    solvedWet=[];
    for j=1:numel(V)
        if ~progress((k-1)*numel(V)+j-1,N*numel(V)), q.cancelled=true; return; end
        target=V(j); exact=find(c.volume==target);
        try
        if target==0, wet=zeros(size(L));
        elseif target==mesh.capacity, wet=L;
        elseif numel(exact)==1, wet=c.wetLength(exact,:);
        else
            if isempty(solvedWet)
                [heights,cancelled]=meshLevelGrid(mesh,c.n,V,c.h,c.volume, ...
                    @()gridProgress((k-1)*numel(V)+j-1,N*numel(V)));
                if cancelled, q.cancelled=true; return; end
                solvedWet=nan(numel(V),numel(L)); finite=isfinite(heights);
                solvedWet(finite,:)=calibrationSensorReadings(sensors,c.n,heights(finite),false);
            end
            wet=solvedWet(j,:);
        end
        q.response(j,k,:)=reshape([100*wet./L,100*sum(wet)/sum(L)],1,1,[]);
        catch
            if ~isempty(progressFailure), rethrow(progressFailure); end
            % Unavailable sample remains NaN, never a fabricated response.
        end
    end
end
function keep=gridProgress(done,total)
    % Callback failures propagate just as they do at sample boundaries.
    try, keep=progress(done,total);
    catch err, progressFailure=err; rethrow(err); end
end
end
