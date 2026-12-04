function [g,V] = meshMassCenter(mesh,n,h)
% Center of mass of uniform-density liquid, in tank coordinates (metres).
% g is a 3-by-1 vector; NaN for an empty liquid region. V is in m^3.
[~,~,V,~,g]=meshGeometry(mesh,n,h,'volume');
if ~isfinite(V) || V<0 || (V>0 && any(~isfinite(g)))
    error('meshMassCenter:InvalidMoment','Invalid liquid volume or first moment (V=%.17g).',V);
end
end
