function drawTankSensors(sensorGroup,sensors,sensorIDs,ro,rd,visible,selected,onSelect)
% Redraw only the contents of the dedicated sensor group. Hidden handles
% must also be deleted, or each refresh leaves stale lines and markers.
 % HandleVisibility='off' objects are omitted by the normal Children getter.
 % allchild includes them regardless of the root ShowHiddenHandles setting.
 if nargin<7, selected=[]; end
 if nargin<8, onSelect=[]; end
 delete(allchild(sensorGroup));
 if ~visible, return; end
 for j=1:numel(sensors)
  s=sensors(j); if ~s.valid, continue; end
  p0=s.p0; p1=s.p1; p=[p0 p1];
  color=[.25 .25 .25]; width=1.2;
  if isequal(j,selected), color=[.55 .15 .7]; width=5.5; end
  base=line('Parent',sensorGroup,'XData',p(1,:),'YData',p(2,:),'ZData',p(3,:), ...
   'Color',color,'LineWidth',width,'Marker','none','HandleVisibility','off');
  attachSelection(base,sensorIDs(j),onSelect);
  mid=(p0+p1)/2;
  label=text('Parent',sensorGroup,'Position',mid.','String',sprintf(' S%d',sensorIDs(j)), ...
   'Color',color,'FontWeight','bold','HandleVisibility','off');
  attachSelection(label,sensorIDs(j),onSelect);
  drawReading(sensorGroup,s,ro(j),[0 .35 .85],'-','o',4,sensorIDs(j),onSelect);
  drawReading(sensorGroup,s,rd(j),[.9 .35 .05],'--','s',2,sensorIDs(j),onSelect);
 end
end
function drawReading(parent,s,r,color,style,marker,width,id,onSelect)
if r.wetLength>0 && all(isfinite(r.wetInterval))
 p0=s.p0; p1=s.p1; t=r.wetInterval;
 p=p0*(1-t)+p1*t;
 obj=line('Parent',parent,'XData',p(1,:),'YData',p(2,:),'ZData',p(3,:), ...
  'Color',color,'LineStyle',style,'LineWidth',width,'HandleVisibility','off');
 attachSelection(obj,id,onSelect);
end
if all(isfinite(r.point))
 obj=line('Parent',parent,'XData',r.point(1),'YData',r.point(2),'ZData',r.point(3), ...
  'Color',color,'Marker',marker,'MarkerSize',7,'LineWidth',1.4, ...
  'LineStyle','none','HandleVisibility','off');
 attachSelection(obj,id,onSelect);
end
end
function attachSelection(obj,id,onSelect)
if isempty(onSelect), return; end
set(obj,'HitTest','on','UserData',id,'ButtonDownFcn',@(src,event)onSelect(id));
if isprop(obj,'PickableParts'), set(obj,'PickableParts','visible'); end
end
