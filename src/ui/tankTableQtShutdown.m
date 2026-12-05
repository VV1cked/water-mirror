function tankTableQtShutdown()
% Remove callbacks into the native module before Octave unloads extensions.
if exist('water_mirror_qt_table','file')==3
    water_mirror_qt_table('__water_mirror_shutdown__');
end
end
