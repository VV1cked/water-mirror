function sol = waterMirror(section, h0, angles0, angles1, options, attitudeAxes)
% WATERMIRROR  Quasi-static liquid plane without a volume mesh.
%   sol = waterMirror(section,h0,angles0,angles1,options)
%   Plane: n.'*r = h; liquid is on the n.'*r <= h side.
%   angles = [roll; pitch], radians. R = Ry(beta)*Rx(alpha) in the attitude frame.
%   Optional sixth argument: signed roll/pitch axis codes (default [1;2]).
%   [c,A] = section(n,h): area centroid (3-vector) and area of
%   the plane section of the internal cavity. Include all wet sections
%   sharing one equilibrium level; exclude holes.
%   h0 must correspond to the desired volume at angles0.
%   options is an optional odeset structure.
%   sol.t and sol.h contain accepted integration steps (plus initial state).
%   sol.stats contains actual RHS calls, accepted steps and solve time.
%   Refine is set to 1 to exclude interpolated output points.

    if nargin < 5 || isempty(options)
        options = odeset('RelTol',1e-8,'AbsTol',1e-9,'MaxStep',0.05);
    end
    if nargin<6, attitudeAxes=[]; end
    B=tankAttitudeFrame(attitudeAxes);
    angles0 = angles0(:);
    angles1 = angles1(:);
    validateattributes(angles0,{'numeric'},{'real','finite','numel',2});
    validateattributes(angles1,{'numeric'},{'real','finite','numel',2});
    validateattributes(h0,{'numeric'},{'real','finite','scalar'});
    delta = angles1-angles0;

    % Parameter t is dimensionless, not physical time.
    options = odeset(options,'Refine',1);
    rhsCalls = 0;
    timer = tic;
    [t,h] = ode45(@rhs,[0 1],h0,options);
    elapsed = toc(timer);
    angles = bsxfun(@plus,t*delta.',angles0.');
    n = zeros(numel(t),3);
    for k=1:numel(t)
        nk = tankAttitudeNormal(angles(k,:),B);
        n(k,:) = nk.';
    end
    sol.t = t;
    sol.h = h;
    sol.angles = angles;
    sol.n = n;
    sol.hFinal = h(end);
    sol.nFinal = n(end,:).';
    sol.stats.acceptedSteps = numel(t)-1;
    sol.stats.rhsCalls = rhsCalls;
    sol.stats.elapsedSeconds = elapsed;
    sol.stats.stepSizes = diff(t);
    sol.stats.completed = (t(end)==1);

    function dh = rhs(tk,hk)
        rhsCalls = rhsCalls+1;
        a = angles0+tk*delta;
        [nk, J] = tankAttitudeNormal(a,B);
        [c,A] = section(nk,hk);
        if ~isscalar(A) || ~isfinite(A) || A<=0 || ...
                numel(c)~=3 || any(~isfinite(c(:)))
            error('waterMirror:EmptySection', ...
                'The plane section has zero or invalid area.');
        end
        dn = J*delta;
        dh = c(:).'*dn;
    end
end

