function test_tankSensorRendering
% Check rendered pixels, not just existence of sensor graphics handles.
% FLTK needs a visible figure for getframe; Qt works with either visibility.
fig=figure('Visible','on','Position',[50 50 640 480]);
cleanup=onCleanup(@()delete(fig)); %#ok<NASGU>
ax=axes('Parent',fig); hold(ax,'on'); view(ax,3); axis(ax,'equal');
mesh=steppedTankMesh;
wall=drawTankWall(ax,mesh);
if exist('OCTAVE_VERSION','builtin'), assert(strcmp(get(wall,'FaceColor'),'none')); end
group=createTankSensorLayer(ax);
s=prepareTankSensors(mesh,[.5 .4 .1 .5 .4 .8;.6 .4 .1 .6 .4 .8]);
r=readTankSensors(s,[0;0;1],.5,'plane');
% Fixed limits prevent auto-scaling from masquerading as a sensor redraw.
axis(ax,[-.1 2.8 -.1 .9 -.1 1.3]);
drawnow; empty=getframe(ax);
drawTankSensors(group,s,[1;2],r,r,true);
drawnow; shown=getframe(ax);
assert(sensorPixels(shown.cdata)>sensorPixels(empty.cdata)+30, ...
    'Sensor objects exist but their colored lines are not visible through the tank.');
drawTankSensors(group,s,[1;2],r,r,false);
drawnow; hidden=getframe(ax);
assert(sensorPixels(hidden.cdata)==sensorPixels(empty.cdata));
drawTankSensors(group,s,[1;2],r,r,true);
drawnow; restored=getframe(ax);
assert(sensorPixels(restored.cdata)>sensorPixels(empty.cdata)+30);
assert(get(wall,'LineWidth')<=.5);
if exist('OCTAVE_VERSION','builtin')
    overlay=get(group,'Parent'); assert(overlay~=ax);
    view(ax,0,0); axis(ax,[0 1 -1 1 0 1]);
    assert(isequal(get(overlay,'View'),get(ax,'View')));
    assert(isequal(get(overlay,'XLim'),get(ax,'XLim')));
    set(wall,'Visible','off'); drawnow; clearFrame=getframe(ax);
    % A completely opaque wall in front of the sensors must not hide them.
    patch('Parent',ax,'Vertices',[0 -.5 0;1 -.5 0;1 -.5 1;0 -.5 1], ...
        'Faces',[1 2 3 4],'FaceColor',[.1 .1 .1],'EdgeColor','none');
    drawnow; covered=getframe(ax);
    assert(sensorPixels(covered.cdata)>.8*sensorPixels(clearFrame.cdata));
    assert(sensorPixels(covered.cdata)>30);
    view(ax,130,25);
    assert(isequal(get(overlay,'CameraPosition'),get(ax,'CameraPosition')));
    assert(isequal(get(overlay,'CameraTarget'),get(ax,'CameraTarget')));
    set(fig,'Position',[50 50 700 520]); drawnow;
    assert(isequal(get(overlay,'Position'),get(ax,'Position')));
end
labels=findall(group,'Tag','TankSensorLabel');
assert(numel(labels)==2);
assert(all(cellfun(@(c)isequal(c,[1 1 1]),get(labels,'BackgroundColor'))));
objects=allchild(group);
assert(all(strcmp(get(objects(1:2),'Type'),'text')));
disp('Tank sensor rendered visibility tests passed.');
end

function count=sensorPixels(rgb)
% The cavity and axes are neutral; wetted sensor lines are blue or orange.
c=double(rgb); red=c(:,:,1); green=c(:,:,2); blue=c(:,:,3);
count=nnz((blue>red+50 & blue>green+30) | (red>green+60 & red>blue+80));
end
