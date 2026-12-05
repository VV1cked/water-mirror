function group=createTankSensorLayer(ax)
% Octave's 3D depth test ignores child-order sorting. A second transparent
% axes draws sensors after the tank, retaining their true 3D coordinates.
parent=ax;
if exist('OCTAVE_VERSION','builtin')
    fig=ancestor(ax,'figure');
    parent=axes('Parent',get(ax,'Parent'),'Units',get(ax,'Units'), ...
        'Position',get(ax,'Position'),'Color','none','Visible','off', ...
        'HandleVisibility','off','HitTest','off','Tag','TankSensorOverlay');
    set(parent,'XLimMode','manual','YLimMode','manual','ZLimMode','manual');
    if isprop(parent,'PositionConstraint'), set(parent,'PositionConstraint','innerposition'); end
    % Manual overlay limits prevent sensor redraws from changing the model's
    % autoscaling. All navigation remains attached to the original axes.
    properties={'Units','Position','XLim','YLim','ZLim','XDir','YDir','ZDir', ...
        'XScale','YScale','ZScale','DataAspectRatio','PlotBoxAspectRatio', ...
        'View','CameraPosition','CameraTarget','CameraUpVector','CameraViewAngle','Projection'};
    connection=linkprop([ax parent],properties);
    setappdata(parent,'TankSensorViewLink',connection);
    set(fig,'CurrentAxes',ax);
end
group=hggroup('Parent',parent,'Tag','TankSensorGraphics');
end
