function q = tankMassCenterMotion(curve)
% Sampled mass-center movement relative to full-tank centroid.
% All coordinates in tank frame (m); empty volume has no centroid.
G=curve.massCenter; V=curve.volume(:);
validateattributes(G,{'numeric'},{'real','size',[numel(V) 3]});
validateattributes(V,{'numeric'},{'real','finite','column','nonnegative','nonempty'});
if V(end)<=0||any(any(~isfinite(G(V>0,:))))||any(any(~isnan(G(V==0,:))))
    error('tankMassCenterMotion:Data','Invalid mass-center samples.');
end
q.reference=G(end,:);
q.delta=bsxfun(@minus,G,q.reference);
q.distance=sqrt(sum(q.delta.^2,2));
valid=V>0;
q.minimum=min(G(valid,:),[],1); q.maximum=max(G(valid,:),[],1);
q.span=q.maximum-q.minimum;
idx=find(valid); [q.maxDistance,j]=max(q.distance(valid)); q.maxIndex=idx(j);
q.maxVolume=V(q.maxIndex);
end
