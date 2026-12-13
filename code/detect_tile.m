function detect_tile(k)

%% Climatology
sst=matfile('outputs/sst_1982_2023_calendar2020.mat');
raw=matfile(getenv('MHW_ARCHIVE'));
time=sst.time;
assert(isequal(time,datenum(1982,1,1):datenum(2023,12,31)))
v=datevec(time);
v(:,1)=2000;
doy=day(datetime(v),'dayofyear');
xs=(k-1)*45+(1:45);
mclim=raw.mclim(xs,:,:);
m90=raw.m90(xs,:,:);

%% Calendar correction and extension
period=[datenum(2019,11,1) datenum(2021,3,1) datenum(2019,12,1) datenum(2021,2,1)
        datenum(2022,10,1) time(end)        datenum(2022,12,1) time(end)];

for i=1:2
    days=find(time>=period(i,1) & time<=period(i,2));
    ix=find(time>=period(i,3) & time<=period(i,4));
    temp=sst.sst_full(xs,:,days);
    mhw_ts=detect_fixed(temp,mclim,m90,doy(days));
    values=mhw_ts(:,:,ismember(days,ix));
    if i==1
        check=ix(1:15);
        assert(isequaln(values(:,:,1:15),raw.mhw_ts(xs,:,check)))
        assert(isequaln(values(:,:,end-14:end),raw.mhw_ts(xs,:,ix(end-14:end))))
    else
        assert(isequal(isfinite(values(:,:,1:22)),isfinite(raw.mhw_ts(xs,:,ix(1:22)))))
    end
    save(sprintf('tiles/tile_%02d_%d.mat',k,i),'xs','ix','values','-v7');
end
end
