function [S_pct,fig]=demo_sensorResponse(response,V_m3,I,sensorIDs,makePlot)
% DEMO_SENSORRESPONSE Evaluate an exported response over a volume range.
% In Calibration select Sensor response / Level, % / All, then export:
% Full domain -> Function (for example Exact) -> sensorResponse.
%
% setup_water_mirror
% V = linspace(0,0.5,51); % m^3; choose volumes within your tank's capacity
% S = demo_sensorResponse(sensorResponse,V,[0 0 -1]);
% S(:,1:end-1) contains individual sensor levels (%); S(:,end) is Total (%).
%
% Optional sensorIDs supplies the actual IDs in calibration/export order:
% S = demo_sensorResponse(sensorResponse,V,[0 0 -1],[1 2 3]);
% Pass false as the fifth argument to calculate without opening a plot.
% I must be a calibrated unit inertia direction; volumes are always SI,
% even when the GUI displays litres. Current-slice/table exports are different.
if nargin<4, sensorIDs=[]; end
if nargin<5, makePlot=true; end
if ~isa(response,'function_handle')||nargin(response)~=4
    error('demo_sensorResponse:Export', ...
        'Use a Full domain / Function export of Sensor response / Level, %% / All.');
end
validateattributes(V_m3,{'numeric'},{'real','finite','vector','nonempty','nonnegative'});
validateattributes(I,{'numeric'},{'real','finite','numel',3});
validateattributes(makePlot,{'logical','numeric'},{'real','scalar','binary'});
I=double(I(:).'); V_m3=double(V_m3(:));
if abs(norm(I)-1)>1e-9
    error('demo_sensorResponse:Direction','I must be a unit direction, e.g. [0 0 -1].');
end
% Exported functions accept scalar volume: evaluate one sample per call.
first=response(V_m3(1),I(1),I(2),I(3));
if ~isnumeric(first)||~isrow(first)||numel(first)<2
    error('demo_sensorResponse:Series','Export All series: sensors followed by Total.');
end
count=numel(first)-1;
if isempty(sensorIDs)
    labels=arrayfun(@(k)sprintf('Sensor column %d',k),1:count,'UniformOutput',false);
else
    validateattributes(sensorIDs,{'numeric'},{'real','finite','integer','positive','vector','numel',count});
    labels=arrayfun(@(id)sprintf('S%d',id),sensorIDs(:).','UniformOutput',false);
end
S_pct=nan(numel(V_m3),count+1); S_pct(1,:)=first;
for k=2:numel(V_m3)
    S_pct(k,:)=response(V_m3(k),I(1),I(2),I(3));
end
% Total is length-weighted: 100*sum(wet lengths)/sum(sensor lengths).
% It is already provided by the export; do not average individual percentages.
fig=[];
if makePlot
    fig=figure('Name','Exported sensorResponse','NumberTitle','off');
    ax=axes('Parent',fig);
    plot(ax,V_m3,S_pct(:,1:count),'-','LineWidth',1.2); hold(ax,'on');
    plot(ax,V_m3,S_pct(:,end),'k--','LineWidth',2);
    grid(ax,'on'); xlabel(ax,'Volume, m^3'); ylabel(ax,'Sensor level, %');
    title(ax,sprintf('Inertia direction [%g %g %g]',I));
    legend(ax,[labels,{'Total'}],'Location','northeast');
    ylim(ax,[-2 102]);
end
end
