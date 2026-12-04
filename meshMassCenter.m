function [g,V] = meshMassCenter(mesh,n,h)
% Center of mass of uniform-density liquid, in tank coordinates (metres).
% g is a 3-by-1 vector; NaN for an empty liquid region. V is in m^3.
[~,~,V,~,g]=meshGeometry(mesh,n,h,'volume');
end
