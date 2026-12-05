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
  color=[.25 .25 .25]; width=1;
  if isequal(j,selected), color=[.55 .15 .7]; width=4.2; end
  base=line('Parent',sensorGroup,'XData',p(1,:),'YData',p(2,:),'ZData',p(3,:), ...
   'Color',color,'LineWidth',width,'Marker','none','HandleVisibility','off');
  attachSelection(base,sensorIDs(j),onSelect);
  drawWetLength(sensorGroup,s,ro(j),[0 .35 .85],'-',3,sensorIDs(j),onSelect);
  drawWetLength(sensorGroup,s,rd(j),[.9 .35 .05],'--',1.5,sensorIDs(j),onSelect);
 end
 % Draw intersections after all sensor lines, then labels last. White
 % marker faces and label backgrounds keep the tank grid out of the glyphs.
 for j=1:numel(sensors)
  if ~sensors(j).valid, continue; end
  drawIntersection(sensorGroup,ro(j),[0 .35 .85],'o',9,sensorIDs(j),onSelect);
  drawIntersection(sensorGroup,rd(j),[.9 .35 .05],'s',6,sensorIDs(j),onSelect);
 end
 for j=1:numel(sensors)
  s=sensors(j); if ~s.valid, continue; end
  color=[.25 .25 .25]; if isequal(j,selected), color=[.55 .15 .7]; end
  mid=(s.p0+s.p1)/2;
  label=text('Parent',sensorGroup,'Position',mid.','String',sprintf(' S%d',sensorIDs(j)), ...
   'Color',color,'FontWeight','bold','BackgroundColor','w','Margin',1, ...
   'HandleVisibility','off','Tag','TankSensorLabel');
  attachSelection(label,sensorIDs(j),onSelect);
 end
end
function drawWetLength(parent,s,r,color,style,width,id,onSelect)
if r.wetLength>0 && all(isfinite(r.wetInterval))
 p0=s.p0; p1=s.p1; t=r.wetInterval;
 p=p0*(1-t)+p1*t;
 obj=line('Parent',parent,'XData',p(1,:),'YData',p(2,:),'ZData',p(3,:), ...
  'Color',color,'LineStyle',style,'LineWidth',width,'HandleVisibility','off');
 attachSelection(obj,id,onSelect);
end
end
function drawIntersection(parent,r,color,marker,markerSize,id,onSelect)
if all(isfinite(r.point))
 obj=line('Parent',parent,'XData',r.point(1),'YData',r.point(2),'ZData',r.point(3), ...
  'Color',color,'Marker',marker,'MarkerSize',markerSize,'MarkerFaceColor','w','LineWidth',1, ...
  'LineStyle','none','HandleVisibility','off','Tag','TankSensorIntersection');
 attachSelection(obj,id,onSelect);
end
end
function attachSelection(obj,id,onSelect)
if isempty(onSelect), return; end
set(obj,'HitTest','on','UserData',id,'ButtonDownFcn',@(src,event)onSelect(id));
if isprop(obj,'PickableParts'), set(obj,'PickableParts','visible'); end
end
