function [P,T] = readTankSTL(filename)
% READTANKSTL Read ASCII or little-endian binary STL without stlread.
% P: N-by-3 vertices; T: M-by-3 face indices. Vertices are initially
% unshared; prepareTankMesh welds exact duplicates and checks topology.
% Coordinates and vertex winding are preserved. Stored normals are ignored.
[fid,msg]=fopen(filename,'rb','ieee-le');
if fid<0, error('readTankSTL:Open','Cannot open STL: %s',msg); end
cleanup=onCleanup(@()fclose(fid)); %#ok<NASGU>
fseek(fid,0,'eof'); bytes=ftell(fid);
if bytes>=84
    fseek(fid,80,'bof');
    count=fread(fid,1,'uint32=>double');
    % Binary STL can have a header starting with "solid". Use size first.
    if numel(count)==1 && bytes==84+50*count
        if count==0, error('readTankSTL:Empty','STL has no faces.'); end
        raw=fread(fid,[50,count],'uint8=>uint8');
        if numel(raw)~=50*count
            error('readTankSTL:Truncated','Incomplete binary STL.');
        end
        values=typecast(reshape(raw(1:48,:),[],1),'single');
        [~,~,endian]=computer;
        if endian=='B', values=swapbytes(values); end
        values=reshape(double(values),12,count);
        P=reshape(values(4:12,:),3,[]).';
        T=reshape(1:3*count,3,[]).';
        checkVertices(P); return;
    end
end
% ASCII grammar: one solid, with three vertices per facet. Names may
% contain spaces. Whitespace, case and decimal exponent are flexible.
fseek(fid,0,'bof'); s=char(fread(fid,inf,'uint8=>uint8').');
if any(s==0)
    error('readTankSTL:Format','Invalid binary STL size or unsupported STL format.');
end
head=regexpi(s,'^\s*solid[ \t]*[^\r\n]*\r?\n','end','once');
tail=regexpi(s,'(?m)^[ \t]*endsolid(?:[ \t][^\r\n]*)?\s*$','start','once');
if isempty(head)||isempty(tail)||tail<=head
    error('readTankSTL:Format','Expected ASCII solid/endsolid or a valid binary STL.');
end
body=s(head+1:tail-1);
num='[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?';
v=['vertex\s+(' num ')\s+(' num ')\s+(' num ')\s+'];
pattern=['facet\s+normal\s+' num '\s+' num '\s+' num '\s+' ...
    'outer\s+loop\s+' v v v 'endloop\s+endfacet'];
[start,stop,~,~,tokens]=regexpi(body,pattern);
if isempty(tokens)
    error('readTankSTL:Empty','STL has no valid facets.');
end
% Reject malformed or skipped facets instead of silently importing holes.
prev=1;
for i=1:numel(start)
    if any(~isspace(body(prev:start(i)-1)))
        error('readTankSTL:Format','Malformed ASCII STL facet.');
    end
    prev=stop(i)+1;
end
if any(~isspace(body(prev:end)))
    error('readTankSTL:Format','Malformed ASCII STL facet.');
end
values=str2double(vertcat(tokens{:}));
P=reshape(values.',3,[]).';
T=reshape(1:3*size(values,1),3,[]).';
checkVertices(P);
end

function checkVertices(P)
if isempty(P)||any(~isfinite(P(:)))
    error('readTankSTL:Vertices','STL has empty or nonfinite vertex coordinates.');
end
end
