function wall=drawTankWall(ax,mesh)
% Draw the cavity without hiding interior sensors in Octave's renderer.
% Octave's OpenGL transparency does not reliably composite interior lines
% through a closed patch. Use a light wireframe there instead of filled faces.
faceColor=[.65 .67 .7]; edgeColor=[.6 .6 .6]; edgeAlpha=.18; width=.5;
if exist('OCTAVE_VERSION','builtin')
    faceColor='none'; edgeColor=[.78 .80 .82]; edgeAlpha=1; width=.25;
end
wall=patch('Parent',ax,'Vertices',mesh.P,'Faces',mesh.T, ...
    'FaceColor',faceColor,'FaceAlpha',.12,'EdgeColor',edgeColor, ...
    'EdgeAlpha',edgeAlpha,'LineWidth',width,'Tag','TankWall');
end
