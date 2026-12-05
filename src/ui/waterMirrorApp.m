function f = waterMirrorApp(filename)
% Interactive comparison for an oriented closed STL internal cavity.
% run_water_mirror                 built-in stepped tank
% run_water_mirror('tank.stl')     STL coordinates must be in metres
% run_water_mirror('project.mat')  restore saved project
tankGraphicsToolkit();
startup=[]; projectPath=''; savedState=[]; initialized=false; dirty=true;
if nargin<1
 mesh=steppedTankMesh;
else
 [~,~,ext]=fileparts(filename);
 if strcmpi(ext,'.mat')
  [startup,mesh,startupSensors]=loadTankProject(filename); projectPath=filename;
 else
  mesh=loadSTL(filename);
 end
end
[attitudeFrame,attitudeAxes]=tankAttitudeFrame();
refV=NaN; ref=[]; unitMode=1; u=tankDisplayUnits(unitMode); unitMenus={};
f=figure('Name','Water mirror | surface mesh','NumberTitle','off', ...
 'Units','normalized','Position',[.03 .06 .94 .86],'Color',[.96 .96 .96]);
[right,pages]=tankWorkspacePages(f,{'Model','Calibration','Solver diagnostics'}, ...
 {'ModelPage','CalibrationPage','DiagnosticsPage'});
modelPage=pages(1); calibrationPage=pages(2); solverPage=pages(3);
workspace=uipanel('Parent',modelPage,'Units','normalized','Position',[.01 .02 .44 .96], ...
 'BorderType','none','Tag','SharedModelWorkspace');
ax=axes('Parent',workspace,'Units','normalized','Position',[.13 .51 .81 .43],'Tag','TankAxes'); hold(ax,'on'); grid(ax,'on'); axis(ax,'equal'); view(ax,3);
xlabel(ax,'x, m'); ylabel(ax,'y, m'); zlabel(ax,'z, m'); title(ax,'Tank coordinates | free-surface contours');
wall=drawTankWall(ax,mesh);
lineO=plot3(ax,NaN,NaN,NaN,'b-','LineWidth',2); lineD=plot3(ax,NaN,NaN,NaN,'--','Color',[.85 .3 .05],'LineWidth',1.5);
cO=plot3(ax,NaN,NaN,NaN,'bo','MarkerFaceColor','b'); cD=plot3(ax,NaN,NaN,NaN,'+','Color',[.85 .3 .05],'MarkerSize',9);
gO=plot3(ax,NaN,NaN,NaN,'bd','MarkerFaceColor','b','MarkerSize',8);
gD=plot3(ax,NaN,NaN,NaN,'s','Color',[.85 .3 .05],'MarkerSize',11,'LineWidth',1.8);
if exist('OCTAVE_VERSION','builtin')
 % Octave's 3D legend retains queued layout events when a project window
 % is deleted and reopened. A fixed color key avoids those peer listeners.
 uicontrol(workspace,'Style','text','Units','normalized','Position',[.03 .955 .47 .035], ...
  'String','ODE: surface / mass center','ForegroundColor',[0 0 1]);
 uicontrol(workspace,'Style','text','Units','normalized','Position',[.50 .955 .48 .035], ...
  'String','Direct: surface / mass center','ForegroundColor',[.85 .3 .05]);
else
 legend(ax,[lineO,lineD,gO,gD],{'ODE surface','Direct surface','ODE mass center','Direct mass center'},'Location','best');
end
massInfo=uicontrol(workspace,'Style','text','Units','normalized','Position',[.035 .37 .94 .13], ...
 'HorizontalAlignment','left','FontName','FixedWidth','FontSize',10,'BackgroundColor',get(f,'Color'));
p=uipanel(workspace,'Title','Angles, volume and method','Units','normalized','Position',[.02 .015 .96 .35]);
la=label(p,[.02 .82 .27 .12],''); lb=label(p,[.02 .67 .27 .12],''); lv=label(p,[.02 .52 .27 .12],'');
a=slider(p,[.30 .83 .67 .10],-180,180,25); b=slider(p,[.30 .68 .67 .10],-180,180,20);
set(a,'Tag','RollAngle'); set(b,'Tag','PitchAngle');
v=slider(p,[.30 .53 .67 .10],0,mesh.capacity,min(.819,mesh.capacity));
volumeLabel=label(p,[.02 .36 .27 .12],'Volume, m^3'); ve=uicontrol(p,'Style','edit','Units','normalized','Position',[.30 .38 .30 .12],'Callback',@editVolume,'Tag','VolumeInput');
cap=label(p,[.62 .36 .36 .12],'');
label(p,[.02 .21 .27 .12],'Solver'); mode=uicontrol(p,'Style','popupmenu','Units','normalized','Position',[.30 .23 .67 .12], ...
 'String',{'Both','ODE only','Direct only'},'Callback',@update);
reset=uicontrol(p,'Style','pushbutton','Units','normalized','Position',[.02 .04 .28 .12],'String','Reset angles','Callback',@resetAngles);
loadButton=uicontrol(p,'Style','pushbutton','Units','normalized','Position',[.32 .04 .28 .12],'String','Load STL','Callback',@importMesh);
diag=uicontrol(p,'Style','checkbox','Units','normalized','Position',[.62 .04 .37 .12],'String','ODE drift history','Value',1,'Callback',@update);
sensorControls=uipanel('Parent',modelPage,'Units','normalized','Position',[.46 .02 .53 .96], ...
 'BorderType','none');
statusBar=uicontrol(f,'Style','text','Units','normalized','Position',[.018 .006 .965 .033], ...
 'HorizontalAlignment','left','String','Ready','Tag','WaterMirrorStatus');
summary=uicontrol(solverPage,'Style','text','Units','normalized','Position',[.025 .05 .35 .91], ...
 'HorizontalAlignment','left','FontName','FixedWidth','FontSize',10,'BackgroundColor',get(f,'Color'));
plotAx=axes('Parent',solverPage,'Position',[.45 .48 .52 .44]); grid(plotAx,'on');
history=uicontrol(solverPage,'Style','popupmenu','Units','normalized','Position',[.40 .40 .57 .055], ...
 'String',{'ODE accepted steps','Direct evaluations'},'Callback',@showHistory);
tab=uitable(solverPage,'Units','normalized','Position',[.40 .03 .57 .35],'RowName',[]);
% The sensor coordinates are fixed in the tank frame, not world coordinates.
sensorXYZ=zeros(0,6); sensorIDs=zeros(0,1); nextID=1; selectedSensor=[];
sensors=prepareTankSensors(mesh,sensorXYZ);
sensorN=[0;0;1]; sensorH=[NaN NaN]; sensorState={'unavailable','unavailable'};
sensorGroup=hggroup('Parent',ax,'Tag','TankSensorGraphics');
% A translucent tank wall and the calculation overlays must not intercept
% sensor clicks. Camera interaction remains available on the axes.
for entry={wall,lineO,lineD,cO,cD,gO,gD}
 obj=entry{1}; set(obj,'HitTest','off');
 if isprop(obj,'PickableParts'), set(obj,'PickableParts','none'); end
end
sensorHeading=uicontrol(sensorControls,'Style','text','Units','normalized','Position',[.025 .945 .95 .045], ...
 'String','Sensor endpoints in tank coordinates (m). Edit the six coordinates.', ...
 'HorizontalAlignment','left');
uicontrol(sensorControls,'Style','pushbutton','Units','normalized','Position',[.025 .89 .22 .05], ...
 'String','Add sensor','Callback',@addSensor);
uicontrol(sensorControls,'Style','pushbutton','Units','normalized','Position',[.255 .89 .24 .05], ...
 'String','Delete selected','Callback',@deleteSensor);
uicontrol(sensorControls,'Style','pushbutton','Units','normalized','Position',[.505 .89 .23 .05], ...
 'String','Add examples','Callback',@addExamples);
showSensors=uicontrol(sensorControls,'Style','checkbox','Units','normalized','Position',[.75 .89 .23 .05], ...
 'String','Show in 3D','Value',1,'Callback',@toggleSensors);
uicontrol(sensorControls,'Style','pushbutton','Units','normalized','Position',[.025 .83 .40 .05], ...
 'String','Add parallel sensors...','Callback',@addParallel);
uicontrol(sensorControls,'Style','text','Units','normalized','Position',[.44 .83 .54 .05], ...
 'String','Common direction + starts + lengths','HorizontalAlignment','left');
uicontrol(sensorControls,'Style','text','Units','normalized','Position',[.025 .775 .24 .045], ...
 'String','Selected sensor','HorizontalAlignment','left');
sensorSelector=uicontrol(sensorControls,'Style','popupmenu','Units','normalized','Position',[.27 .775 .70 .045], ...
 'String',{'None'},'Callback',@selectFromList,'Tag','SensorSelector');
sensorTable=uitable(sensorControls,'Units','normalized','Position',[.025 .60 .95 .165], ...
 'ColumnName',{'ID','x0','y0','z0','x1','y1','z1','Geometry'}, ...
 'ColumnEditable',[false true(1,6) false], ...
 'ColumnWidth',{40 65 65 65 65 65 65 120},'RowName',[],'Tag','SensorCoordinates', ...
 'CellEditCallback',@editSensor,'CellSelectionCallback',@selectSensor);
sensorInfo=uicontrol(sensorControls,'Style','text','Units','normalized','Position',[.025 .49 .95 .10], ...
 'HorizontalAlignment','left','String','');
readingHeading=uicontrol(sensorControls,'Style','text','Units','normalized','Position',[.025 .445 .95 .04], ...
 'String','Readings: blue ODE / orange Direct; distances in metres.', ...
 'HorizontalAlignment','left');
readingTable=uitable(sensorControls,'Units','normalized','Position',[.025 .02 .95 .42], ...
 'ColumnName',{'ID','Method','State','Wet, m','Wet, %','Dry, m','t','From P0, m','Intersection XYZ, m','Depth P0, m','Depth P1, m','Detail'}, ...
 'ColumnWidth',{40 62 100 74 66 74 62 86 180 85 85 180}, ...
 'RowName',[],'ColumnEditable',false(1,12),'Tag','SensorReadings');
odeData=[]; directData=[]; busy=false;
[calibrationChanged,calibrationIO]=createCalibrationPanel(calibrationPage,@calibrationSnapshot,@showCalibrationPoint,@refreshDirty,@currentAttitudeAxes);
projectMenu=uimenu(f,'Label','Project');
uimenu(projectMenu,'Label','Open...','Callback',@openProject,'Accelerator','O');
uimenu(projectMenu,'Label','Save','Callback',@saveProject,'Accelerator','S');
uimenu(projectMenu,'Label','Save As...','Callback',@saveProjectAs);
axesMenu=uimenu(projectMenu,'Label','Attitude axes...','Callback',@chooseAttitudeAxes,'Separator','on','Tag','AttitudeAxesMenu');
syncAttitudeLabel();
unitsMenu=uimenu(f,'Label','Units','Tag','DisplayUnitsMenu');
unitNames={'m / m^3','m / L','mm / m^3','mm / L'};
for k=1:4
 unitMenus{k}=uimenu(unitsMenu,'Label',unitNames{k},'Tag',sprintf('DisplayUnits%d',k),'Callback',@(~,~)changeUnits(k));
end
applyUnits(1);
% Add only geometrically validated example sensors; custom meshes may
% admit none of the generic candidates. The user can always enter endpoints.
if isempty(startup)
 insertExamples();
 tankWorkspaceTab(right,modelPage);

 update([],[]);
else
 applyProject(startup,mesh,startupSensors);
end
if ~isempty(startup), savedState=captureProject(); dirty=false; end
initialized=true; setProjectTitle();
set(f,'CloseRequestFcn',@closeProject);

function axes=currentAttitudeAxes()
 axes=attitudeAxes;
end
function syncAttitudeLabel()
 set(p,'Title',sprintf('Roll %s | Pitch %s | Up %s',axisName(attitudeAxes(1)), ...
    axisName(attitudeAxes(2)),axisName(find(attitudeFrame(:,3),1)*sum(attitudeFrame(:,3)))));
 set(axesMenu,'Label',sprintf('Attitude axes (%s, %s)...',axisName(attitudeAxes(1)),axisName(attitudeAxes(2))));
end
function name=axisName(code)
 names='XYZ'; prefix='+'; if code<0, prefix='-'; end
 name=[prefix names(abs(code))];
end
function chooseAttitudeAxes(~,~)
 if ~projectAvailable(), return; end
 codes=[1 -1 2 -2 3 -3]; names=arrayfun(@axisName,codes,'UniformOutput',false);
 [i,ok]=listdlg('PromptString','Positive roll axis in STL coordinates', ...
    'ListString',names,'SelectionMode','single','InitialValue',find(codes==attitudeAxes(1)), ...
    'Name','Roll axis');
 if ~ok, return; end
 roll=codes(i); options=codes(abs(codes)~=abs(roll));
 names=arrayfun(@axisName,options,'UniformOutput',false);
 idx=find(options==attitudeAxes(2),1); if isempty(idx), idx=1; end
 [j,ok]=listdlg('PromptString','Positive pitch axis (perpendicular to roll)', ...
    'ListString',names,'SelectionMode','single','InitialValue',idx,'Name','Pitch axis');
 if ~ok, return; end
 [newFrame,newAxes]=tankAttitudeFrame([roll;options(j)]);
 if isequal(attitudeAxes,newAxes), return; end
 attitudeAxes=newAxes; attitudeFrame=newFrame; refV=NaN; ref=[];
 syncAttitudeLabel(); calibrationIO.setAxes(attitudeAxes); update([],[]);
end
function setAngles(alpha,beta)
 % Keep saved/requested angles, including values outside the default slider span.
 set(a,'Value',0); set(a,'Min',min(-180,alpha),'Max',max(180,alpha),'Value',alpha);
 set(b,'Value',0); set(b,'Min',min(-180,beta),'Max',max(180,beta),'Value',beta);
end
function changeUnits(k)
 if busy||calibrationIO.isRunning(), return; end
 applyUnits(k);
 syncSensorTable(); refreshSensors(); renderModelReadouts();
end
function applyUnits(k)
 unitMode=k; u=tankDisplayUnits(k);
 for j=1:numel(unitMenus)
  if j==k, state='on'; else, state='off'; end
  set(unitMenus{j},'Checked',state);
 end
 set(volumeLabel,'String',['Volume, ' u.volumeName]);
 set(sensorHeading,'String',['Sensor endpoints in tank coordinates (' u.lengthName '). Edit the six coordinates.']);
 set(readingHeading,'String',['Readings: blue ODE / orange Direct; distances in ' u.lengthName '.']);
 set(sensorTable,'ColumnName',{'ID',['x0, ' u.lengthName],['y0, ' u.lengthName],['z0, ' u.lengthName], ...
  ['x1, ' u.lengthName],['y1, ' u.lengthName],['z1, ' u.lengthName],'Geometry'});
 set(readingTable,'ColumnName',{'ID','Method','State',['Wet, ' u.lengthName],'Wet, %', ...
  ['Dry, ' u.lengthName],'t',['From P0, ' u.lengthName],['Intersection XYZ, ' u.lengthName], ...
  ['Depth P0, ' u.lengthName],['Depth P1, ' u.lengthName],'Detail'});
 calibrationIO.setUnits(k);
end
function renderModelReadouts()
 target=get(v,'Value');
 set(ve,'String',sprintf('%.17g',target*u.volume));
 set(cap,'String',sprintf('Max %.7g %s',mesh.capacity*u.volume,u.volumeName));

 if target==0
  set(massInfo,'String','Mass center: undefined (empty tank).'); return;
 end
 go=[get(gO,'XData');get(gO,'YData');get(gO,'ZData')];
 gd=[get(gD,'XData');get(gD,'YData');get(gD,'ZData')];
 if target==mesh.capacity
  if all(isfinite(go)), g=go; else, g=gd; end
  if all(isfinite(g)), msg=sprintf('Full tank G = [%+.7g %+.7g %+.7g] %s',g*u.length,u.lengthName);
  else, msg='Full tank mass center unavailable; see Command Window.'; end
 else
  msg='';
  names={'ODE','Direct'}; points={go,gd};
  for k=1:2
   if strcmp(sensorState{k},'disabled'), continue; end
   g=points{k};
   if all(isfinite(g))
    msg=[msg sprintf('%s G = [%+.7g %+.7g %+.7g] %s\n',names{k},g*u.length,u.lengthName)];
   else
    msg=[msg sprintf('%s mass center unavailable; see Command Window.\n',names{k})];
   end
  end
  if all(isfinite(go))&&all(isfinite(gd))
   msg=[msg sprintf('Mass center difference: %.3e %s',norm(go-gd)*u.length,u.lengthName)];
  end
 end
 set(massInfo,'String',msg);
end
function showCalibrationPoint(alpha,beta,volume)
 if busy, return; end
 if ~isfinite(volume)||volume<0||volume>mesh.capacity+4*eps(mesh.capacity)
  errordlg('Invalid calibration volume for current geometry.','Calibration'); return;
 end
 setAngles(alpha,beta); set(v,'Value',min(volume,mesh.capacity));
 tankWorkspaceTab(right,modelPage);
 update([],[]);
end
function setProjectTitle()
 if isempty(projectPath), name='Untitled'; else, [~,name,ext]=fileparts(projectPath); name=[name ext]; end
 if dirty, name=[name ' *']; end
 set(f,'Name',['Water mirror | ' name]);
end
function refreshDirty(varargin)
 if ~initialized||busy||calibrationIO.isRunning()||~ishandle(f), return; end
 dirty=tankProjectChanged(savedState,captureProject());
 setProjectTitle();
end
function closeProject(~,~)
 if ~projectAvailable(), return; end
 if confirmReplacement('Close project'), delete(f); end
end
function ok=confirmReplacement(action)
 refreshDirty(); ok=true;
 if ~dirty, return; end
 answer=questdlg('Save changes to the current project?',action,'Save','Discard','Cancel','Save');
 switch answer
  case 'Save', ok=saveProject([],[]);
  case 'Discard', ok=true;
  otherwise, ok=false;
 end
end
function tf=projectAvailable()
 tf=~busy && ~calibrationIO.isRunning();
 if ~tf, errordlg('Stop the active calculation before opening or saving a project.','Project'); end
end
function project=captureProject()
 tabs=[solverPage modelPage calibrationPage]; % stable original indices 1..3
 selected=find(tabs==tankWorkspaceTab(right),1);
 [az,el]=view(ax);
 project=struct('format','water-mirror-project','version',1, ...
  'vertices',mesh.P,'faces',mesh.T,'sensorXYZ',sensorXYZ,'sensorIDs',sensorIDs, ...
  'nextSensorID',nextID,'anglesDeg',[get(a,'Value');get(b,'Value')], ...
   'attitudeAxes',attitudeAxes, ...
  'volume',get(v,'Value'),'solver',get(mode,'Value'),'driftHistory',get(diag,'Value'), ...
  'showSensors',get(showSensors,'Value'),'history',get(history,'Value'), ...
  'selectedTab',selected,'viewAngles',[az el],'displayUnits',unitMode,'calibration',calibrationIO.capture());
end
function ok=saveProject(~,~)
 ok=false; if ~projectAvailable(), return; end
 if isempty(projectPath), ok=saveProjectAs([],[]); return; end
 ok=writeProject(projectPath);
end
function ok=saveProjectAs(~,~)
 ok=false; if ~projectAvailable(), return; end
 if isempty(projectPath), default='tank_project.mat'; else, default=projectPath; end
 [name,folder]=uiputfile('*.mat','Save water-mirror project',default);
 if isequal(name,0), return; end
 [~,~,ext]=fileparts(name);
 if isempty(ext), name=[name '.mat'];
 elseif ~strcmpi(ext,'.mat'), errordlg('Use the .mat extension.','Project'); return; end
 ok=writeProject(fullfile(folder,name));
end
function ok=writeProject(filename)
 ok=false;
 try
  project=captureProject();
  saveTankProject(filename,project);
 catch err
  errordlg(err.message,'Save project'); return;
 end
 projectPath=filename; savedState=project; dirty=false; setProjectTitle(); ok=true;
end
function openProject(~,~)
 if ~projectAvailable(), return; end
 [name,folder]=uigetfile('*.mat','Open water-mirror project');
 if isequal(name,0), return; end
 filename=fullfile(folder,name);
 try
  [project,newMesh,newSensors]=loadTankProject(filename);
 catch err
  errordlg(err.message,'Open project'); return;
 end
 % Validate before asking to discard/save the current session.
 if ~confirmReplacement('Open project'), return; end
 initialized=false;
 applyProject(project,newMesh,newSensors);
 projectPath=filename; savedState=captureProject(); dirty=false;
 initialized=true; setProjectTitle();
end
function applyProject(project,newMesh,newSensors)
 mesh=newMesh; sensors=newSensors; sensorXYZ=project.sensorXYZ;
 sensorIDs=project.sensorIDs; nextID=project.nextSensorID; selectedSensor=[];
 refV=NaN; ref=[];
 [attitudeFrame,attitudeAxes]=tankAttitudeFrame(project.attitudeAxes); syncAttitudeLabel();
 applyUnits(project.displayUnits);
 syncSensorTable();
 set(v,'Value',0); set(v,'Max',mesh.capacity,'Value',project.volume);
 setAngles(project.anglesDeg(1),project.anglesDeg(2));
 set(mode,'Value',project.solver); set(diag,'Value',project.driftHistory);
 set(showSensors,'Value',project.showSensors);
 set(wall,'Vertices',mesh.P,'Faces',mesh.T);
 axis(ax,'auto'); axis(ax,'equal'); view(ax,project.viewAngles(1),project.viewAngles(2));
 calibrationIO.restore(project.calibration);
 update([],[]);
 % update chooses the history based on solver mode; restore the saved
 % selector afterwards so the saved view is reproduced.
 set(history,'Value',project.history); showHistory([],[]);
 % Both legacy Sensors (2) and legacy Model (4) restore the merged Model.
 tabs=[solverPage modelPage calibrationPage modelPage];
 tankWorkspaceTab(right,tabs(project.selectedTab));

end
function [m,xyz,ids]=calibrationSnapshot
 m=mesh; xyz=sensorXYZ; ids=sensorIDs;
end
function h=label(parent,pos,str)
 h=uicontrol(parent,'Style','text','Units','normalized','Position',pos,'String',str,'HorizontalAlignment','left');
end
function h=slider(parent,pos,lo,hi,val)
 h=uicontrol(parent,'Style','slider','Units','normalized','Position',pos,'Min',lo,'Max',hi,'Value',val,'SliderStep',[.01 .1],'Callback',@update);
end
function resetAngles(~,~)
 setAngles(0,0); update([],[]);
end
function editVolume(~,~)
 q=str2double(strrep(get(ve,'String'),',','.'))/u.volume;
 if ~isreal(q)||~isfinite(q)||q<0||q>mesh.capacity+4*eps(mesh.capacity)
  set(ve,'String',sprintf('%.17g',get(v,'Value')*u.volume)); errordlg('Invalid target volume.'); return;
 end
 set(v,'Value',min(q,mesh.capacity)); update([],[]);
end
function importMesh(~,~)
 if busy, return; end
 [name,folder]=uigetfile('*.stl'); if isequal(name,0), return; end
 try
  new=loadSTL(fullfile(folder,name));
 catch err, errordlg(err.message,'STL import'); return; end
 fill=get(v,'Value')/mesh.capacity; mesh=new; refV=NaN; ref=[];
 % Retain coordinates, but revalidate against the new cavity.
 revalidateSensors(); calibrationChanged();
 set(v,'Value',0); set(v,'Max',mesh.capacity,'Value',fill*mesh.capacity);
 set(wall,'Vertices',mesh.P,'Faces',mesh.T); axis(ax,'auto'); axis(ax,'equal');
 update([],[]);
end
function update(~,~)
 if busy, return; end
 busy=true; set(statusBar,'String','Calculating model...'); clean=onCleanup(@unlock); %#ok<NASGU>
 target=get(v,'Value'); deg=[get(a,'Value');get(b,'Value')]; ang=tankAttitudeRadians(deg);
 n=tankAttitudeNormal(ang,attitudeFrame);
  inertia=-n;
 sensorN=n; sensorH=[NaN NaN]; sensorState={'unavailable','unavailable'};
 method=get(mode,'Value');
 if method==2, sensorState{2}='disabled'; elseif method==3, sensorState{1}='disabled'; end
 set(la,'String',sprintf('Roll: %+.2f deg',deg(1))); set(lb,'String',sprintf('Pitch: %+.2f deg',deg(2)));
 set(lv,'String',sprintf('Fill: %.3f %%',100*target/mesh.capacity)); set(ve,'String',sprintf('%.17g',target));
 set(cap,'String',sprintf('Max %.7g m^3',mesh.capacity));
  set(p,'Title',sprintf('Roll %s | Pitch %s | I = [%+.3f %+.3f %+.3f]',axisName(attitudeAxes(1)),axisName(attitudeAxes(2)),inertia));

 clearPlot(lineO,cO); clearPlot(lineD,cD); setPoint(gO,nan(3,1)); setPoint(gD,nan(3,1));
 odeData=[]; directData=[]; go=nan(3,1); gd=nan(3,1); massText='';
 set(massInfo,'String','');
 msg=sprintf('Mesh: %d triangles | Capacity %.9g m^3\nTarget %.9g m^3 | roll %+.2f, pitch %+.2f\nInertia direction: [%+.8g %+.8g %+.8g]\n',size(mesh.T,1),mesh.capacity,target,deg(1),deg(2),inertia);
 if target==0||target==mesh.capacity
  set(summary,'String',[msg 'Empty/full tank: no free surface. No iterations.']);
  if target==0
   set(massInfo,'String','Mass center: undefined (empty tank).');
  else
   hfull=max(mesh.Q*n)+mesh.anchor*n+mesh.scale;
   [g,info]=showMass(mesh,n,hfull,gO,'Full tank');
   if get(mode,'Value')==3, setPoint(gO,nan(3,1)); end
   if get(mode,'Value')~=2, setPoint(gD,g); end
   set(massInfo,'String',info);
  end
  if target==0, limitState='empty'; else, limitState='full'; end
  for ii=1:2
   if ~strcmp(sensorState{ii},'disabled'), sensorState{ii}=limitState; end
  end
  refreshSensors(); showHistory([],[]); return;
 end
 hO=NaN; hD=NaN;
 if method~=3
  try
   if ~isequal(refV,target)
    ref=meshLevel(mesh,attitudeFrame(:,3),target); refV=target;
   end
   if ~ref.converged, error('Initial level is not regular or root did not converge.'); end
   opts=odeset('RelTol',1e-9,'AbsTol',1e-10*mesh.scale,'MaxStep',.025);
   sol=waterMirror(@(nn,hh)meshSection(mesh,nn,hh),ref.h,[0;0],ang,opts,attitudeAxes);
   if ~sol.stats.completed, error('Incomplete integration.'); end
   hO=sol.hFinal; [cc,A,V,S]=meshGeometry(mesh,n,hO,'both'); drawSurface(lineO,cO,S,cc);
   sensorH(1)=hO; sensorState{1}='plane';
   [go,infoO]=showMass(mesh,n,hO,gO,'ODE'); massText=[massText infoO];
   N=sol.stats.acceptedSteps; drift=nan(N+1,1); drift(end)=V-target; dc=1; maxText='not sampled';
   if get(diag,'Value')
    timer=tic;
    for i=1:N, drift(i)=meshVolume(mesh,sol.n(i,:).',sol.h(i))-target; end
    dc=N+1; maxText=sprintf('%.3e (%.3gs)',max(abs(drift)),toc(timer));
   end
   odeData=[(0:N).',sol.t,[0;diff(sol.t)],sol.angles*180/pi,sol.h,[0;diff(sol.h)],drift];
   msg=[msg sprintf(['ODE h %.10g | A %.7g | dV %+.3e\n' ...
    '  steps %d | section calls %d | solve %.4gs\n' ...
    '  h0 %.9g | setup %d calls / %.4gs (cached)\n' ...
    '  diagnostic calls %d | max drift %s\n' ...
    '  dt min/mean/max %.3g / %.3g / %.3g\n'],hO,A,V-target,N,sol.stats.rhsCalls,sol.stats.elapsedSeconds,ref.h,ref.calls,ref.seconds,dc,maxText,min(sol.stats.stepSizes),mean(sol.stats.stepSizes),max(sol.stats.stepSizes))];
  catch err
   msg=[msg sprintf('ODE FAILED: %s\n',err.message)];
   reportFailure('ODE',err);
   if ~all(isfinite(go)) && isempty(massText)
    massText=sprintf('ODE mass center: calculation failed; see Command Window.\n');
   end
  end
 end
 if method~=2
  try
   d=meshLevel(mesh,n,target); directData=d.history;
   if ~d.converged, error('Root not regular or did not converge.'); end
   hD=d.h; [cc,~,~,S]=meshGeometry(mesh,n,hD,'section'); drawSurface(lineD,cD,S,cc);
   sensorH(2)=hD; sensorState{2}='plane';
   [gd,infoD]=showMass(mesh,n,hD,gD,'Direct'); massText=[massText infoD];
   msg=[msg sprintf('Direct h %.10g | A %.7g | dV %+.3e\n  steps %d | combined calls %d | solve %.4gs\n',hD,d.area,d.volume-target,d.steps,d.calls,d.seconds)];
  catch err
   msg=[msg sprintf('DIRECT FAILED: %s\n',err.message)];
   reportFailure('Direct',err);
   if ~all(isfinite(gd))
    massText=[massText sprintf('Direct mass center: calculation failed; see Command Window.\n')];
   end
  end
 end
 if isfinite(hO)&&isfinite(hD), msg=[msg sprintf('ODE - direct: dh = %+.3e m\n',hO-hD)]; end
 if all(isfinite(go)) && all(isfinite(gd))
  massText=[massText sprintf('Mass center difference: %.3e m',norm(go-gd))];
 end
 if isempty(massText), massText='No valid solution; see Command Window.'; end
 set(massInfo,'String',massText);
 set(summary,'String',msg); if method==3, set(history,'Value',2); elseif method==2, set(history,'Value',1); end
 refreshSensors(); showHistory([],[]);
end
function unlock
 busy=false;
 if ishandle(statusBar)
  valid=sum([sensors.valid]);
  state='Ready';
  if any(strcmp(sensorState,'unavailable')), state='Solver unavailable: see diagnostics'; end
  set(statusBar,'String',sprintf('%s | %.6g / %.6g %s (%.2f%%) | %d/%d valid sensors', ...
   state,get(v,'Value')*u.volume,mesh.capacity*u.volume,u.volumeName,100*get(v,'Value')/mesh.capacity,valid,numel(sensors)));
  renderModelReadouts();
 end
 refreshDirty();
end
function syncSensorTable
 count=numel(sensorIDs);
 data=cell(count,8);
 if count>0
  data(:,1)=num2cell(sensorIDs);
  data(:,2:7)=num2cell(sensorXYZ*u.length);
  data(:,8)={sensors.status}.';
 end
 set(sensorTable,'Data',data);
 syncSensorSelection();
end
function syncSensorSelection()
 names=cell(numel(sensorIDs)+1,1); names{1}='None';
 rows=repmat({' '},numel(sensorIDs),1);
 for k=1:numel(sensorIDs), names{k+1}=sprintf('S%d | %s',sensorIDs(k),sensors(k).status); end
 idx=1;
 if ~isempty(selectedSensor)&&selectedSensor<=numel(sensorIDs)
  idx=selectedSensor+1; rows{selectedSensor}='>';
 end
 set(sensorSelector,'Value',1,'String',names); set(sensorSelector,'Value',idx);
 set(sensorTable,'RowName',rows);
end
function revalidateSensors
 sensors=prepareTankSensors(mesh,sensorXYZ);
 syncSensorTable();
end
function insertExamples
 % Try vertical sensors at three x stations, centered in y, spanning
 % the middle half of the bounding box height. No convexity assumption.
 lo=min(mesh.P,[],1); hi=max(mesh.P,[],1); delta=hi-lo;
 xyz=zeros(3,6); fractions=[.2 .5 .8];
 for j=1:3
  p0=lo+delta.*[fractions(j) .5 .25]; p1=lo+delta.*[fractions(j) .5 .75];
  xyz(j,:)=[p0 p1];
 end
 candidate=prepareTankSensors(mesh,xyz);
 for j=1:numel(candidate)
  if candidate(j).valid && ~any(all(bsxfun(@eq,sensorXYZ,xyz(j,:)),2))
   sensorXYZ(end+1,:)=xyz(j,:); sensorIDs(end+1,1)=nextID; nextID=nextID+1;
   sensors(end+1,1)=candidate(j);
  end
 end
 syncSensorTable();
end
function addExamples(~,~)
 if busy, return; end
 before=numel(sensorIDs); insertExamples(); refreshSensors();
 if numel(sensorIDs)~=before, calibrationChanged(); refreshDirty(); end
 if numel(sensorIDs)==before
  set(sensorInfo,'String','No new valid example segments. Use Add sensor and edit coordinates.');
 end
end
function addParallel(~,~)
 if busy, return; end
 lo=min(mesh.P,[],1); hi=max(mesh.P,[],1); d=hi-lo;
 initial=[lo+d.*[.2 .5 .25];lo+d.*[.5 .5 .25];lo+d.*[.8 .5 .25]];
 direction=[0 0 1]; lengths=.5*d(3);
 if ~isempty(selectedSensor)&&selectedSensor<=numel(sensors)&&sensors(selectedSensor).valid
  s=sensors(selectedSensor); initial=s.p0.'; direction=(s.p1-s.p0).'/s.length; lengths=s.length;
 end
 answer=inputdlg({'Common direction dx dy dz (normalized automatically)', ...
  ['Start points x y z, one row per sensor (' u.lengthName '); separate values by spaces'], ...
  ['Length (' u.lengthName '): one common value or one per start point']}, ...
  'Add parallel sensors',[1 65;5 65;2 65], ...
  {num2str(direction,17),strtrim(sprintf('%.17g %.17g %.17g\n',initial.'*u.length)),num2str(lengths*u.length,17)});
 if isempty(answer), return; end
 try
  dir=parseNumbers(answer{1});
  rows=regexp(strtrim(dialogText(answer{2})),'[\r\n;]+','split');
  rows=rows(~cellfun(@(x)isempty(strtrim(x)),rows));
  starts=zeros(numel(rows),3);
  for k=1:numel(rows)
   q=parseNumbers(rows{k});
   if numel(q)~=3, error('Start row %d must contain exactly three coordinates.',k); end
   starts(k,:)=q;
  end
  [xyz,prepared]=prepareParallelSensors(mesh,dir,starts/u.length,parseNumbers(answer{3})/u.length);
 catch err
  errordlg(err.message,'Parallel sensors'); return;
 end
 count=size(xyz,1);
 sensorXYZ=[sensorXYZ;xyz]; sensorIDs=[sensorIDs;(nextID:nextID+count-1).'];
 sensors=[sensors(:);prepared(:)]; nextID=nextID+count;
 selectedSensor=numel(sensorIDs);
 syncSensorTable(); calibrationChanged(); refreshSensors();
end
function addSensor(~,~)
 if busy, return; end
 sensorXYZ(end+1,:)=nan(1,6); sensorIDs(end+1,1)=nextID; nextID=nextID+1;
 selectedSensor=numel(sensorIDs); revalidateSensors(); calibrationChanged(); refreshSensors();
end
function selectSensor(~,event)
 if isempty(event.Indices)||busy, return; end
 row=event.Indices(1,1);
 if row<=numel(sensorIDs), selectedSensor=row; refreshSensorGraphics(); end
end
function selectFromList(~,~)
 if busy, syncSensorSelection(); return; end
 row=get(sensorSelector,'Value')-1;
 if row==0, selectedSensor=[]; else, selectedSensor=row; end
 refreshSensorGraphics();
end
function selectFromModel(id)
 if busy||~strcmp(get(f,'SelectionType'),'normal'), return; end
 row=find(sensorIDs==id,1);
 if isempty(row), return; end
 selectedSensor=row;
 tankWorkspaceTab(right,modelPage);
 refreshSensorGraphics();
end
function deleteSensor(~,~)
 if busy || isempty(selectedSensor) || selectedSensor>numel(sensorIDs), return; end
 sensorXYZ(selectedSensor,:)=[]; sensorIDs(selectedSensor)=[]; sensors(selectedSensor)=[];
 selectedSensor=[]; syncSensorTable(); calibrationChanged(); refreshSensors();
end
function editSensor(~,event)
 if busy, syncSensorTable(); return; end
 if isempty(event.Indices), return; end
 row=event.Indices(1); col=event.Indices(2)-1;
 if row<1 || row>size(sensorXYZ,1) || col<1 || col>6, syncSensorTable(); return; end
 value=event.NewData;
 if ischar(value), value=str2double(strrep(value,',','.')); end
 if ~isnumeric(value)||~isscalar(value)||~isreal(value)||isinf(value)
  syncSensorTable(); return;
 end
 % NaN (including blank cells) is an incomplete draft, not a sensor.
 sensorXYZ(row,col)=value/u.length; selectedSensor=row;
 sensors(row)=prepareTankSensors(mesh,sensorXYZ(row,:));
 syncSensorTable(); calibrationChanged(); refreshSensors();
end
function toggleSensors(~,~)
 if ~busy, refreshSensors(); end
end
function refreshSensors
 % Reuse validated coordinates; only the plane and liquid state change.
 ro=readTankSensors(sensors,sensorN,sensorH(1),sensorState{1});
 rd=readTankSensors(sensors,sensorN,sensorH(2),sensorState{2});
 data=cell(0,12); validCount=sum([sensors.valid]);
 for j=1:numel(sensors)
  for k=1:2
   if strcmp(sensorState{k},'disabled'), continue; end
   if k==1, r=ro(j); name='ODE'; else, r=rd(j); name='Direct'; end
   point='--';
   if all(isfinite(r.point)), point=sprintf('[%.6g %.6g %.6g]',r.point*u.length); end
   data(end+1,:)={sensorIDs(j),name,r.status,number(r.wetLength*u.length), ...
    number(100*r.wetFraction),number(r.dryLength*u.length),number(r.t), ...
    number(r.distanceFromStart*u.length),point,number(r.depths(1)*u.length),number(r.depths(2)*u.length),r.detail}; %#ok<AGROW>
  end
 end
 set(readingTable,'Data',data);
 info=sprintf('%d sensors | %d valid | %d incomplete/invalid. Select a row to delete.', ...
     numel(sensors),validCount,numel(sensors)-validCount);
 if ~isempty(selectedSensor) && selectedSensor<=numel(sensors)
  s=sensors(selectedSensor);
  info=[info sprintf('\nSelected S%d: %s. %s',sensorIDs(selectedSensor),s.status,s.detail)];
 end
 set(sensorInfo,'String',info);
 drawTankSensors(sensorGroup,sensors,sensorIDs,ro,rd,get(showSensors,'Value'),selectedSensor,@selectFromModel);
 if ~busy, unlock(); end
end
function refreshSensorGraphics()
 % Selection is presentation only, no solver execution or data replacement.
 syncSensorSelection();
 ro=readTankSensors(sensors,sensorN,sensorH(1),sensorState{1});
 rd=readTankSensors(sensors,sensorN,sensorH(2),sensorState{2});
 if ~isempty(selectedSensor)&&selectedSensor<=numel(sensors)
  s=sensors(selectedSensor);
  set(sensorInfo,'String',sprintf('%d/%d valid | Selected S%d: %s. %s',sum([sensors.valid]),numel(sensors),sensorIDs(selectedSensor),s.status,s.detail));
 else
  set(sensorInfo,'String',sprintf('%d/%d valid | No sensor selected.',sum([sensors.valid]),numel(sensors)));
 end
 drawTankSensors(sensorGroup,sensors,sensorIDs,ro,rd,get(showSensors,'Value'),selectedSensor,@selectFromModel);
end
function showHistory(~,~)
 cla(plotAx); grid(plotAx,'on');
 if get(history,'Value')==1
  set(tab,'ColumnName',{'k','t','dt','alpha, deg','beta, deg','h, m','dh, m','dV, m^3'},'Data',scientific(odeData,[3 7 8],8));
  if size(odeData,1)>1, plot(plotAx,odeData(2:end,1),odeData(2:end,3),'b.-'); end
  ylabel(plotAx,'dt'); xlabel(plotAx,'Accepted step');
 else
  set(tab,'ColumnName',{'eval','h, m','dV, m^3','A, m^2','bracket, m','V, m^3'},'Data',scientific(directData,[3 5],6));
  if ~isempty(directData), semilogy(plotAx,directData(:,1),max(abs(directData(:,3)),realmin),'o-'); end
  ylabel(plotAx,'|dV|, m^3'); xlabel(plotAx,'Geometry evaluation');
 end
 grid(plotAx,'on');
end
end
function str=dialogText(str)
if ischar(str)&&size(str,1)>1, str=cellstr(str); end
if iscell(str), str=sprintf('%s\n',str{:}); end
end
function values=parseNumbers(str)
% Strict numeric tokens; no eval or str2num. Decimal point, not comma.
tokens=regexp(strtrim(dialogText(str)),'[\s,;]+','split');
values=str2double(tokens);
if isempty(values)||any(~isfinite(values))||~isreal(values)
 error('Enter finite real numbers separated by spaces. Use a decimal point.');
end
end
function value=number(x)
if isfinite(x), value=sprintf('%.7g',x); else, value='--'; end
end
function out=scientific(x,cols,ncols)
if isempty(x), out=cell(0,ncols); return; end
out=num2cell(x); for k=cols, for j=1:size(x,1), out{j,k}=sprintf('%+.3e',x(j,k)); end, end
end
function [g,info]=showMass(mesh,n,h,marker,method)
% A failed optional postprocess must not discard a valid free surface.
g=nan(3,1);
try
 [candidate,V]=meshMassCenter(mesh,n,h);
 if V<=0 || any(~isfinite(candidate))
  error('run_water_mirror:MassCenter','No finite mass center for volume %.17g.',V);
 end
 setPoint(marker,candidate); g=candidate;
 info=sprintf('%s G = [%+.6f %+.6f %+.6f] m\n',method,g);
catch err
 setPoint(marker,g);
 reportFailure([method ' mass center'],err);
 info=sprintf('%s mass center failed: see Command Window.\n',method);
end
end
function reportFailure(stage,err)
fprintf(2,'water-mirror: %s: %s (%s)\n',stage,err.message,err.identifier);
for k=1:numel(err.stack)
 fprintf(2,'  %s:%d (%s)\n',err.stack(k).file,err.stack(k).line,err.stack(k).name);
end
fprintf(2,'  meshGeometry: %s\n  meshMassCenter: %s\n',which('meshGeometry'),which('meshMassCenter'));
end
function setPoint(p,g)
set(p,'XData',g(1),'YData',g(2),'ZData',g(3));
end
function clearPlot(l,c)
set(l,'XData',NaN,'YData',NaN,'ZData',NaN); set(c,'XData',NaN,'YData',NaN,'ZData',NaN);
end
function drawSurface(l,c,S,cc)
if isempty(S), return; end
X=[S(:,1),S(:,4),nan(size(S,1),1)].'; Y=[S(:,2),S(:,5),nan(size(S,1),1)].'; Z=[S(:,3),S(:,6),nan(size(S,1),1)].';
set(l,'XData',X(:),'YData',Y(:),'ZData',Z(:)); set(c,'XData',cc(1),'YData',cc(2),'ZData',cc(3));
end
function mesh=loadSTL(filename)
[P,T]=readTankSTL(filename); mesh=prepareTankMesh(P,T);
end
