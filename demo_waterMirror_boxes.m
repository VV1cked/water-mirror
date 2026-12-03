function demo_waterMirror_boxes
% DEMO_WATERMIRROR  Interactive, mesh-free stepped tank.
% Sliders: installation angles in degrees and target filling fraction.
% Volume may also be entered numerically in m^3.
% Each solution starts from the horizontal plane for the selected volume
% to avoid accumulating integration drift. Volume is checked, not corrected.
% Assumes all sections share a common equilibrium liquid level.
    boxes = [0.0 1.4  0.0 0.8   0.00 0.90;
             1.4 2.2  0.1 0.7   0.20 1.20;
             2.2 2.7  0.2 0.55  0.35 0.95];
    a0 = [0;0];
    initialHeight = 0.55;
    section = @(n,h) tankSection(n,h,boxes);
    options = odeset('RelTol',1e-9,'AbsTol',1e-10,'MaxStep',0.025);
    capacity = sum(prod(boxes(:,2:2:6)-boxes(:,1:2:5),2));
    defaultVolume = tankVolume([0;0;1],initialHeight,boxes);

    fig = figure('Name','Water mirror - interactive', ...
        'NumberTitle','off','Color',[.96 .96 .96], ...
        'Units','normalized','Position',[.05 .08 .90 .82]);
    ax = axes('Parent',fig,'Units','normalized','Position',[.065 .40 .46 .54]);
    hold(ax,'on'); grid(ax,'on'); axis(ax,'equal'); view(ax,3);
    xlabel(ax,'x, m'); ylabel(ax,'y, m'); zlabel(ax,'z, m');
    xlim(ax,[-.1 2.8]); ylim(ax,[-.1 .9]); zlim(ax,[-.1 1.3]);
    title(ax,'Free surface in tank coordinates');
    water = cell(size(boxes,1),1);
    for k=1:size(boxes,1)
        b=boxes(k,:); xy=footprint(b);
        v=[xy,repmat(b(5),4,1);xy,repmat(b(6),4,1)];
        faces=[1 2 3 4;5 6 7 8;1 2 6 5;2 3 7 6;3 4 8 7;4 1 5 8];
        patch('Parent',ax,'Vertices',v,'Faces',faces, ...
            'FaceColor',[.6 .6 .6],'FaceAlpha',.08,'EdgeColor',[.45 .45 .45]);
        water{k}=patch('Parent',ax,'XData',NaN,'YData',NaN,'ZData',NaN, ...
            'FaceColor',[.15 .55 .9],'FaceAlpha',.65,'EdgeColor',[.1 .35 .7]);
    end
    centroid = plot3(ax,NaN,NaN,NaN,'ko','MarkerFaceColor','k');

    controls = uipanel('Parent',fig,'Title','Installation angles and liquid volume', ...
        'Units','normalized','Position',[.035 .035 .49 .32]);
    alphaLabel = uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.02 .78 .26 .15],'HorizontalAlignment','left');
    betaLabel = uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.02 .59 .26 .15],'HorizontalAlignment','left');
    alpha = uicontrol(controls,'Style','slider','Units','normalized', ...
        'Position',[.30 .80 .66 .13],'Min',-45,'Max',45,'Value',25, ...
        'SliderStep',[1/90 5/90],'Callback',@update);
    beta = uicontrol(controls,'Style','slider','Units','normalized', ...
        'Position',[.30 .61 .66 .13],'Min',-45,'Max',45,'Value',20, ...
        'SliderStep',[1/90 5/90],'Callback',@update);
    volumeLabel = uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.02 .40 .26 .15],'HorizontalAlignment','left');
    volume = uicontrol(controls,'Style','slider','Units','normalized', ...
        'Position',[.30 .42 .66 .13],'Min',0,'Max',capacity, ...
        'Value',defaultVolume,'SliderStep',[.01 .10],'Callback',@update);
    uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.02 .22 .26 .13],'String','Volume, m^3', ...
        'HorizontalAlignment','left');
    volumeEdit = uicontrol(controls,'Style','edit','Units','normalized', ...
        'Position',[.30 .23 .32 .15],'Callback',@editVolume, ...
        'HorizontalAlignment','left');
    uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.64 .22 .34 .15],'HorizontalAlignment','left', ...
        'String',sprintf('Max: %.6g m^3',capacity));
    reset = uicontrol(controls,'Style','pushbutton','Units','normalized', ...
        'Position',[.02 .035 .28 .15],'String','Reset angles','Callback',@resetAngles);
    referenceLabel = uicontrol(controls,'Style','text','Units','normalized', ...
        'Position',[.33 .025 .64 .15],'HorizontalAlignment','left');

    summary = uicontrol(fig,'Style','text','Units','normalized', ...
        'Position',[.55 .68 .43 .30],'HorizontalAlignment','left', ...
        'FontName','FixedWidth','FontSize',10,'BackgroundColor',get(fig,'Color'));
    stepTable = uitable('Parent',fig,'Units','normalized', ...
        'Position',[.55 .035 .43 .34], ...
        'ColumnName',{'k','t','dt','alpha, deg','beta, deg','h, m','dh, m','dV, m^3'}, ...
        'ColumnWidth',{38 72 72 78 78 84 84 94},'RowName',[], ...
        'ColumnEditable',false(1,8));
    stepAx = axes('Parent',fig,'Units','normalized','Position',[.60 .46 .35 .18]);
    stepLine = plot(stepAx,NaN,NaN,'b.-'); grid(stepAx,'on');
    xlabel(stepAx,'Accepted step k'); ylabel(stepAx,'dt');
    title(stepAx,'Adaptive integration step size');

    update([],[]);

    function resetAngles(~,~)
        set(alpha,'Value',0); set(beta,'Value',0);
        update([],[]);
    end

    function editVolume(~,~)
        V = str2double(strrep(get(volumeEdit,'String'),',','.'));
        if ~isreal(V) || ~isfinite(V) || V<0 || V>capacity+4*eps(capacity)
            set(volumeEdit,'String',sprintf('%.15g',get(volume,'Value')));
            errordlg(sprintf('Enter a volume between 0 and %.6g m^3.',capacity), ...
                'Invalid volume');
            return;
        end
        % Decimal entry of the displayed capacity may round by a few ulps.
        if abs(V-capacity)<=4*eps(capacity), V=capacity; end
        set(volume,'Value',V);
        update([],[]);
    end

    function update(~,~)
        V0 = get(volume,'Value');
        h0 = horizontalLevel(V0,capacity,boxes);
        set(volumeLabel,'String',sprintf('Fill: %.2f %%',100*V0/capacity));
        set(volumeEdit,'String',sprintf('%.15g',V0));
        if V0==0 || V0==capacity
            set(referenceLabel,'String','No free surface');
        else
            set(referenceLabel,'String',sprintf('Horizontal h0 = %.6g m',h0));
        end
        deg = [get(alpha,'Value');get(beta,'Value')];
        set(alphaLabel,'String',sprintf('alpha: %+.2f',deg(1)));
        set(betaLabel,'String',sprintf('beta:  %+.2f',deg(2)));
        set([alpha,beta,volume,volumeEdit,reset],'Enable','off');
        cleanup = onCleanup(@enableSliders); %#ok<NASGU>
        try
            if V0==0 || V0==capacity
                showLimit(deg,V0);
                return;
            end
            sol = waterMirror(section,h0,a0,deg*pi/180,options);
            if ~sol.stats.completed
                error('Integration did not reach the requested angles.');
            end
            n=sol.nFinal; h=sol.hFinal;
            [c,A]=section(n,h);
            N=sol.stats.acceptedSteps;
            dV=zeros(N+1,1);
            for i=1:N+1
                dV(i)=tankVolume(sol.n(i,:).',sol.h(i),boxes)-V0;
            end
            dt=sol.stats.stepSizes;
            data=[(0:N).',sol.t,[0;dt],sol.angles*180/pi, ...
                sol.h,[0;diff(sol.h)],dV];
            % Display the volume drift in scientific notation even if tiny.
            cells=num2cell(data);
            for i=1:N+1
                cells{i,8}=sprintf('%+.3e',dV(i));
            end
            for k=1:size(boxes,1)
                p=sectionFootprint(n,h,boxes(k,:));
                if size(p,1)>=3
                    z=(h-p*n(1:2))/n(3);
                    set(water{k},'XData',p(:,1),'YData',p(:,2),'ZData',z,'Visible','on');
                else
                    set(water{k},'Visible','off');
                end
            end
            set(centroid,'XData',c(1),'YData',c(2),'ZData',c(3));
            set(stepTable,'Data',cells);
            set(stepLine,'XData',1:N,'YData',dt);
            set(stepAx,'XLim',[0 max(1,N+1)],'YLimMode','auto');
            msg=sprintf([ ...
                'Plane: n = [%+.6f %+.6f %+.6f]\n' ...
                'h = %.9f m    Area = %.6f m^2\n' ...
                'Volume = %.9f m^3    Target = %.9f\n' ...
                'Fill = %.3f %%    Reference h0 = %.6f m\n' ...
                'Final dV = %+.3e m^3    Max |dV| = %.3e\n' ...
                'Accepted steps: %d    RHS calls: %d\n' ...
                'dt min / mean / max: %.3g / %.3g / %.3g\n' ...
                'Integration time: %.3f s'], ...
                n(1),n(2),n(3),h,A,V0+dV(end),V0,100*V0/capacity,h0,dV(end),max(abs(dV)), ...
                N,sol.stats.rhsCalls,min(dt),mean(dt),max(dt),sol.stats.elapsedSeconds);
            set(summary,'String',msg,'ForegroundColor',[0 0 0]);
        catch err
            % Avoid presenting the old geometry as a new successful result.
            for k=1:numel(water), set(water{k},'Visible','off'); end
            set(centroid,'XData',NaN,'YData',NaN,'ZData',NaN);
            set(stepTable,'Data',cell(0,8));
            set(stepLine,'XData',NaN,'YData',NaN);
            set(summary,'String',['Calculation failed: ' err.message], ...
                'ForegroundColor',[.75 0 0]);
            warning('demo_waterMirror:UpdateFailed','%s',err.message);
        end
    end

    function showLimit(deg,V)
        % A fully empty or full closed tank has no free water surface.
        % Show zero integration steps rather than a fictitious plane.
        for k=1:numel(water), set(water{k},'Visible','off'); end
        set(centroid,'XData',NaN,'YData',NaN,'ZData',NaN);
        set(stepTable,'Data',cell(0,8));
        set(stepLine,'XData',NaN,'YData',NaN);
        set(stepAx,'XLim',[0 1],'YLimMode','auto');
        if V==0, state='Empty'; else, state='Full'; end
        msg=sprintf([ ...
            '%s tank - no free surface\n' ...
            'Angles: alpha = %+.2f, beta = %+.2f deg\n' ...
            'Volume = %.9f m^3    Target = %.9f\n' ...
            'Fill = %.3f %%    Area = 0 m^2\n' ...
            'Final dV = 0 (by definition)\n' ...
            'Accepted steps: 0    RHS calls: 0\n' ...
            'Step sizes: not applicable'], ...
            state,deg(1),deg(2),V,V,100*V/capacity);
        set(summary,'String',msg,'ForegroundColor',[0 0 0]);
    end

    function enableSliders
        controlsToEnable = [alpha,beta,volume,volumeEdit,reset];
        for k=1:numel(controlsToEnable)
            if ishandle(controlsToEnable(k)), set(controlsToEnable(k),'Enable','on'); end
        end
    end
end

function h = horizontalLevel(V,capacity,boxes)
% Exact piecewise-linear inverse of V(h) for the horizontal stepped tank.
% Between consecutive floor/ceiling heights the section area is constant.
    levels=unique([boxes(:,5);boxes(:,6)]);
    if V<=0, h=levels(1); return; end
    if V>=capacity, h=levels(end); return; end
    areas=(boxes(:,2)-boxes(:,1)).*(boxes(:,4)-boxes(:,3));
    remaining=V;
    for i=1:numel(levels)-1
        lo=levels(i); hi=levels(i+1);
        A=sum(areas(boxes(:,5)<=lo & boxes(:,6)>=hi));
        if A<=0, continue; end
        layer=A*(hi-lo);
        if remaining<=layer
            h=lo+remaining/A;
            return;
        end
        remaining=remaining-layer;
    end
    % Only reachable due to rounding close to full capacity.
    h=levels(end);
end

function [c,A] = tankSection(n,h,boxes)
% Analytic plane section: clip each chamber's xy footprint against
% its floor and ceiling, then use polygon area and first moments.
% This example's geometry routine is intended only for n_z>0.
    checkNormal(n);
    A=0; M=zeros(3,1);
    for k=1:size(boxes,1)
        p=sectionFootprint(n,h,boxes(k,:));
        [a,q]=polygonMoments(p);
        if a==0, continue; end
        ak=a/n(3);
        ck=[q;(h-n(1:2).'*q)/n(3)];
        A=A+ak; M=M+ak*ck;
    end
    if A>0, c=M/A; else, c=[NaN;NaN;NaN]; end
end

function p = sectionFootprint(n,h,b)
    checkNormal(n);
    p=clipHalfPlane(footprint(b),n(1:2),h-n(3)*b(5));
    p=clipHalfPlane(p,-n(1:2),n(3)*b(6)-h);
end

function V = tankVolume(n,h,boxes)
% Independent volume check via the difference of two integrals of
% max(0,z_plane-z_bound) over each chamber footprint. No volume mesh.
    checkNormal(n);
    V=0;
    for k=1:size(boxes,1)
        b=boxes(k,:); p=footprint(b);
        V=V+positiveDepth(p,n,h,b(5))-positiveDepth(p,n,h,b(6));
    end
end

function v = positiveDepth(p,n,h,z0)
    p=clipHalfPlane(p,n(1:2),h-n(3)*z0);
    [A,c]=polygonMoments(p);
    if A==0, v=0; else, v=A*((h-n(1:2).'*c)/n(3)-z0); end
end

function checkNormal(n)
    if n(3)<=1e-8
        error('demo_waterMirror:Orientation','Example requires n_z > 1e-8.');
    end
end

function p = footprint(b)
    p=[b(1) b(3);b(2) b(3);b(2) b(4);b(1) b(4)];
end

function q = clipHalfPlane(p,w,d)
% Retain w.'*[x;y] <= d by exact segment/line intersection (up to FP).
    q=zeros(0,2);
    if isempty(p), return; end
    prev=p(end,:); fp=prev*w-d;
    for k=1:size(p,1)
        cur=p(k,:); fc=cur*w-d;
        if (fp<=0)~=(fc<=0)
            q(end+1,:)=prev+(fp/(fp-fc))*(cur-prev); %#ok<AGROW>
        end
        if fc<=0, q(end+1,:)=cur; end %#ok<AGROW>
        prev=cur; fp=fc;
    end
end

function [A,c] = polygonMoments(p)
% Shoelace formula in local coordinates for area and centroid.
    A=0; c=[NaN;NaN];
    if size(p,1)<3, return; end
    o=p(1,:); q=bsxfun(@minus,p,o); r=q([2:end,1],:);
    w=q(:,1).*r(:,2)-r(:,1).*q(:,2);
    s=sum(w);
    if s==0, return; end
    A=abs(s)/2;
    c=(o+sum(bsxfun(@times,q+r,w),1)/(3*s)).';
end
