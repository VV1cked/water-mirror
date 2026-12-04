function result = mirrorSegment(n,h,p0,p1,tol)
% MIRRORSEGMENT Position of the plane n'*r=h relative to a 3-D segment.
% n is unit normal, liquid half-space n'*r <= h. All points and distances
% are in tank coordinates (metres). Row or column vectors are accepted.
% tol is an optional absolute signed-distance tolerance in metres.
% The default is 16 ulps at the scale of the supplied coordinates/offset.
% Classification and clipping treat distances within tol as zero.
% signedDistances and depths retain unsnapped values.
% No cavity containment test: lengths refer to the half-space, not wall
% intersections. A finite mirror plane must exist (h is not NaN).
validateattributes(n,{'numeric'},{'real','finite','numel',3});
validateattributes(h,{'numeric'},{'real','finite','scalar'});
validateattributes(p0,{'numeric'},{'real','finite','numel',3});
validateattributes(p1,{'numeric'},{'real','finite','numel',3});
n=double(n(:)); h=double(h); p0=double(p0(:)); p1=double(p1(:));
if abs(norm(n)-1)>1e-12
    error('mirrorSegment:Normal','Normal must have unit length.');
end
if nargin<5 || isempty(tol)
    tol=16*eps(max(abs([p0;p1;h])));
else
    validateattributes(tol,{'numeric'},{'real','finite','scalar','nonnegative'});
    tol=double(tol);
end
s=[n.'*p0-h; n.'*p1-h]; L=norm(p1-p0);
if any(~isfinite(s)) || ~isfinite(L)
    error('mirrorSegment:Range','Segment projection or length is not finite.');
end
d=s; d(abs(d)<=tol)=0;
side=sign(d);
result=struct('status','','signedDistances',s,'depths',-s, ...
    'endpointSide',side,'length',L,'t',NaN,'point',nan(3,1), ...
    'distanceFromStart',NaN,'wetInterval',[NaN NaN], ...
    'wetLength',0,'dryLength',L,'wetFraction',NaN,'tolerance',tol);
% A zero-length segment is a point, not an overlapping line interval.
if all(side==0)
    if L==0
        result.status='touching'; result.t=0;
    else
        result.status='coplanar';
    end
elseif any(side==0)
    result.status='touching';
    if side(1)==0, result.t=0; else, result.t=1; end
elseif side(1)~=side(2)
    result.status='crossing';
    % Scale before adding magnitudes to avoid overflow in d0-d1.
    v=abs(d); v=v/max(v);
    result.t=v(1)/sum(v);
elseif side(1)<0
    result.status='below';
else
    result.status='above';
end
if isfinite(result.t)
    t=result.t;
    result.point=(1-t)*p0+t*p1;
    result.distanceFromStart=t*L;
end
% Closed wet half-space. A point on the plane counts as a zero-length
% wet interval if its other endpoint is above the plane.
if all(side<=0)
    result.wetInterval=[0 1];
elseif all(side>0)
    % No wet points.
elseif side(1)<=0
    result.wetInterval=[0 result.t];
else
    result.wetInterval=[result.t 1];
end
if all(isfinite(result.wetInterval))
    fraction=result.wetInterval(2)-result.wetInterval(1);
else
    fraction=0;
end
result.wetLength=L*fraction;
result.dryLength=L-result.wetLength;
if L>0, result.wetFraction=fraction; end
end
