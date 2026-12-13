function assemble

%% Grid cell MHW
src=getenv('MHW_ARCHIVE');
dest='outputs/MHW_noaa_1982_2023_calendar2020.mat';
tmp=[dest '.part.mat'];
copyfile(src,tmp,'f');
fileattrib(tmp,'+w');
m=matfile(tmp,'Writable',true);
assert(isequal(size(m,'mhw_ts'),[360 180 14975]))
for i=1:2
    for k=1:8
        a=load(sprintf('tiles/tile_%02d_%d.mat',k,i));
        assert(isequal(a.xs,(k-1)*45+(1:45)))
        m.mhw_ts(a.xs,:,a.ix)=a.values;
    end
end
s=matfile('outputs/sst_1982_2023_calendar2020.mat');
m.time=s.time;
m.lon=s.lon;
m.lat=s.lat;
assert(isequal(size(m,'mhw_ts'),[360 180 numel(s.time)]))
clear m
movefile(tmp,dest,'f');
end
