function footprints

%% Daily centers and lifetime radii
load('outputs/tracks_oisst_1982_2023_calendar2020.mat','tracks','lon','lat','time')
dv=datevec(time);
monthid=(dv(:,1)-1982)*12+dv(:,2);
nd=cellfun(@numel,{tracks.day});
starts=cellfun(@(x)x(1),{tracks.day});
ends=cellfun(@(x)x(end),{tracks.day});
[radius,tracks_line]=spn(tracks,lon,lat);
radius=radius(:)';
assert(all(isfinite(radius) & radius>0))
save('metrics/radius_projected.mat','radius','-v7');
save('metrics/index.mat','nd','starts','ends','-v7');
save('metrics/geometry.mat','tracks_line','-v7');

%% Monthly footprints
for m=1:504
    d=find(monthid==m);
    events=find(starts<=d(end) & ends>=d(1));
    pix=cell(numel(events),1);
    rows=pix;
    for h=1:numel(events)
        i=events(h);
        tr=tracks(i);
        js=find(tr.day>=d(1) & tr.day<=d(end));
        ps=cell(numel(js),1);
        rs=zeros(numel(js),7);
        for v=1:numel(js)
            j=js(v);
            dp=tr.day(j)-d(1)+1;
            ps{v}=uint16(sub2ind([360 180],double(tr.xloc{j}(:)),double(tr.yloc{j}(:))));
            rs(v,:)=[i j dp numel(ps{v}) tracks_line{i}(j,:) nd(i)];
        end
        pix{h}=vertcat(ps{:});
        rows{h}=rs;
    end
    pix=vertcat(pix{:});
    rows=vertcat(rows{:});
    assert(sum(rows(:,4))==numel(pix))
    save(sprintf('metrics/pixels_%04d%02d.mat',dv(d(1),1),dv(d(1),2)),'pix','rows','-v7');
end
end
