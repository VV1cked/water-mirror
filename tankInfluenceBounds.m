function [lo,hi]=tankInfluenceBounds(A)
% Ignore unavailable samples, but leave rows with no available data NaN.
B=A; B(~isfinite(B))=Inf; lo=min(B,[],2); lo(isinf(lo))=NaN;
B=A; B(~isfinite(B))=-Inf; hi=max(B,[],2); hi(isinf(hi))=NaN;
end
