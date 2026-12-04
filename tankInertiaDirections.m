function D=tankInertiaDirections(D)
% Normalize nonzero finite direction rows without overflow.
validateattributes(D,{'numeric'},{'real','finite','2d','ncols',3,'nonempty'});
D=double(D); s=max(abs(D),[],2);
if any(s==0), error('tankInertiaDirections:Zero','Zero inertia has no free-surface direction.'); end
D=bsxfun(@rdivide,D,s); D=bsxfun(@rdivide,D,sqrt(sum(D.^2,2)));
% Remove roundoff duplicates from alternative sphere charts.
[~,i]=unique(round(D*1e13),'rows','stable'); D=D(sort(i),:);
end
