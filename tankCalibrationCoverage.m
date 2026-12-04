function report = tankCalibrationCoverage(result)
% Open-volume-interval observability of ideal continuous sensor readings.
% Each sensor endpoint projection is a calibration event. Between events
% a nonparallel sensor is either responsive or saturated. A parallel
% sensor can jump at an event but cannot resolve a finite volume interval.
% No interpolation onto a common volume grid, no point-count weighting.
template=struct('alphaDeg',0,'betaDeg',0,'intervals',zeros(0,3), ...
    'blindVolume',0,'blindPercent',0,'largestBlindVolume',0);
report=repmat(template,numel(result.curves),1);
xyz=result.sensorXYZ;
for k=1:numel(result.curves)
    c=result.curves(k); h=c.h(:); v=c.volume(:);
    p0=xyz(:,1:3)*c.n; p1=xyz(:,4:6)*c.n;
    low=min(p0,p1); high=max(p0,p1);
    % Same coordinate-scale contact convention as the sensor readout.
    tol=16*eps(max([max(abs(xyz),[],2),abs(p0),abs(p1)],[],2));
    moving=high-low>tol;
    % Preserve event boundaries for nonmoving sensors: a step reading
    % distinguishes the blind intervals on its two sides.
    breaks=zeros(0,1);
    for j=find(~moving).'
        [~,a]=min(abs(h-low(j))); [~,b]=min(abs(h-high(j)));
        breaks=[breaks;v(a);v(b)]; %#ok<AGROW>
    end
    breaks=unique(breaks);
    count=zeros(numel(h)-1,1);
    for j=find(moving).'
        count=count+double(h(1:end-1)<high(j)&h(2:end)>low(j));
    end
    keep=diff(v)>0;
    rows=[v(1:end-1),v(2:end),count]; rows=rows(keep,:);
    % Collapse consecutive intervals with identical active count. A
    % zero-volume gap adds no blind capacity and needs no interpolation.
    merged=zeros(size(rows)); n=0;
    for j=1:size(rows,1)
        if n>0&&merged(n,2)==rows(j,1)&&merged(n,3)==rows(j,3)&& ...
                ~ismember(rows(j,1),breaks)
            merged(n,2)=rows(j,2);
        else
            n=n+1; merged(n,:)=rows(j,:);
        end
    end
    merged=merged(1:n,:);
    widths=merged(merged(:,3)==0,2)-merged(merged(:,3)==0,1);
    report(k).alphaDeg=c.alphaDeg; report(k).betaDeg=c.betaDeg;
    report(k).intervals=merged;
    report(k).blindVolume=sum(widths);
    report(k).blindPercent=100*sum(widths)/result.capacity;
    report(k).largestBlindVolume=max([0;widths]);
end
end
