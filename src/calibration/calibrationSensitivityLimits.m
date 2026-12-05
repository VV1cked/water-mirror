function [Kleft,Kright] = calibrationSensitivityLimits(mesh,n,hh,vol,area,sensors,wet)
% One-sided limits of (L(V+dV)-L(V))/dV for fixed orientation.
% The reported mirror area is zero at empty/full; the geometric section
% limits used here are independent of that display convention.
% NaN denotes only a side outside the admissible volume domain.
% +/-Inf denotes a genuine infinite quotient (including sensor jumps).
% A zero-volume plateau is crossed to its nearest varying branch.
n=n(:); ns=numel(sensors); count=numel(hh);
shift=mesh.anchor*n;
% Work in the centered frame so that coincident vertex levels stay
% coincident when computing the oriented one-sided section limits.
local=mesh; local.anchor=zeros(1,3);
levels=unique(mesh.Q*n);
H=hh-shift;
tolH=32*eps(max([mesh.scale;abs(hh(:));abs(shift)]));
at=128*eps(mesh.scale^2);
Kleft=nan(count,ns); Kright=Kleft;
ends=zeros(ns,2); lens=zeros(1,ns); coordinateScale=zeros(1,ns);
for k=1:ns
    ends(k,:)=[n.'*(sensors(k).p0-mesh.anchor.'), ...
        n.'*(sensors(k).p1-mesh.anchor.')];
    lens(k)=sensors(k).length;
    coordinateScale(k)=max(abs([sensors(k).p0;sensors(k).p1]));
end
low=min(ends,[],2).'; high=max(ends,[],2).'; delta=high-low;
% These depend on the sampled plane and sensor, not on the volume side.
contact=16*eps(bsxfun(@max,abs(hh(:)),coordinateScale));
% Cache section activity for geometric intervals, evaluated only on demand
% if a local section has zero area. A nonzero quadratic section cannot
% vanish at its midpoint for a valid open polyhedral cavity interval.
intervalActive=nan(max(0,numel(levels)-1),1);
for j=1:count
    h=H(j);
    % Snap only to an actual projected vertex within arithmetic roundoff.
    [distance,idx]=min(abs(levels-h));
    atVertex=distance<=tolH;
    if atVertex, h=levels(idx); end
    for side=[-1 1]
        if (side<0 && vol(j)==0)||(side>0 && vol(j)==mesh.capacity)
            continue; % no admissible volume perturbation in this direction
        end
        edge=h;
        if atVertex || area(j)==0
            A=limitArea(edge,side);
        else
            A=area(j);
        end
        if atVertex && A<=at, A=0; end
        % At a flat interval V does not change locally. Move to the first
        % interval in the requested direction where V can change.
        if A==0
            if side>0
                interval=find(levels>edge,1,'first')-1;
                if isempty(interval), interval=numel(levels); end
            else
                interval=find(levels<edge,1,'last');
                if isempty(interval), interval=0; end
            end
            found=false;
            while interval>=1 && interval<numel(levels)
                if isnan(intervalActive(interval))
                    mid=levels(interval)+(levels(interval+1)-levels(interval))/2;
                    if mid==levels(interval)||mid==levels(interval+1)
                        error('calibrationSensitivityLimits:Resolution','Cannot resolve a geometric interval.');
                    end
                    [~,am]=meshGeometry(local,n,mid,'section');
                    if ~isfinite(am)||am < -at
                        error('calibrationSensitivityLimits:Area','Invalid section area in volume branch.');
                    end
                    intervalActive(interval)=am>0;
                end
                if intervalActive(interval)
                    if side>0, edge=max(h,levels(interval));
                    else, edge=min(h,levels(interval+1)); end
                    A=limitArea(edge,side);
                    if any(levels==edge) && A<=at, A=0; end
                    found=true; break;
                end
                interval=interval+side;
            end
            if ~found
                error('calibrationSensitivityLimits:Branch','No varying volume branch at h=%.17g, side=%d.',hh(j),side);
            end
        end
        % Apply the same one-sided sensor law to all sensors together.
        t=contact(j,:); e=repmat(edge,1,ns);
        snap=abs(e-low)<=t; e(snap)=low(snap);
        snap=abs(e-high)<=t; e(snap)=high(snap);
        parallel=delta<=t; regular=~parallel;
        lim=zeros(1,ns); slope=lim;
        lim(regular)=lens(regular).*max(0,min(1,(e(regular)-low(regular))./delta(regular)));
        filled=parallel & (e>high | (e>=low & e<=high & side>0));
        lim(filled)=lens(filled);
        moving=regular & ((e>low & e<high)|(e==low & side>0)|(e==high & side<0));
        slope(moving)=lens(moving)./delta(moving);
        jump=lim-wet(j,:);
        jumpTol=64*eps(lens);
        jumpTol(regular)=jumpTol(regular)+lens(regular).*t(regular)./delta(regular);
        out=zeros(1,ns);
        if A==0, out(moving)=Inf; else, out(moving)=slope(moving)/A; end
        discontinuity=abs(jump)>jumpTol;
        out(discontinuity)=sign(jump(discontinuity))*side*Inf;
        if side<0, Kleft(j,:)=out; else, Kright(j,:)=out; end
    end
end

function A=limitArea(h,side)
    % meshGeometry uses the right-hand section convention. Reversing
    % both normal and plane offset gives the original left-hand limit.
    [~,A]=meshGeometry(local,side*n,side*h,'section');
    if ~isfinite(A)||A < -at
        error('calibrationSensitivityLimits:Area','Invalid one-sided area at h=%.17g.',h+shift);
    end
    A=max(0,A);
end
end
