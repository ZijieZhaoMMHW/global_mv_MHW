function extend_sst
original='outputs/sst_1982_2022_calendar2020.mat';
partial='outputs/sst_1982_2023_calendar2020.part.mat';
p.lon=(.5:359.5)';p.lat=(-89.5:89.5)';p.time=datenum(1982,1,1):datenum(2022,12,31);
lon=p.lon;lat=p.lat; dates=datenum(2023,1,1):datenum(2023,12,31);
full_time=[p.time dates]; assert(isequal(full_time,datenum(1982,1,1):datenum(2023,12,31)));
sst_2023=NaN(360,180,numel(dates));
for j=1:numel(dates)
 day=dates(j); f=fullfile(getenv('NOAA23'),['oisst-avhrr-v02r01.' datestr(day,'yyyymmdd') '.nc']);
 assert(strcmp(ncreadatt(f,'time','units'),'days since 1978-01-01 12:00:00'));
 assert(datenum(1978,1,1)+double(ncread(f,'time'))==day);
 assert(strncmp(ncreadatt(f,'/','time_coverage_start'),datestr(day,29),10));
 x=double(ncread(f,'lon')); y=double(ncread(f,'lat'));
 assert(isequal(x(:),(.125:.25:359.875)') && isequal(y(:),(-89.875:.25:89.875)'));
 a=double(squeeze(ncread(f,'sst'))); a(abs(a)>1000)=NaN;
 F=griddedInterpolant({x(:),y(:)},a,'linear','linear');
 sst_2023(:,:,j)=F({lon(:),lat(:)});
end
copyfile(original,partial,'f'); prev=matfile(original); dest=matfile(partial,'Writable',true);
n=numel(p.time); dest.sst_full(:,:,n+(1:365))=sst_2023;
for start=1:32:n
 ix=start:min(n,start+31);
 assert(isequaln(prev.sst_full(:,:,ix),dest.sst_full(:,:,ix)));
end
assert(isequaln(sst_2023,dest.sst_full(:,:,n+(1:365))));
dest.time=full_time; dest.lon=lon; dest.lat=lat;
time=dates; save('outputs/sst_2023_1deg.mat','sst_2023','lon','lat','time','-v7.3');
ix=find(p.time>=datenum(2020,1,1)&p.time<datenum(2021,1,1));time=p.time(ix);sst_2020=prev.sst_full(:,:,ix);
save('outputs/sst_2020_1deg.mat','sst_2020','lon','lat','time','-v7.3');
fprintf('Validated %d previous days and %d official NOAA dates. Final %s\n',n,numel(dates),datestr(full_time(end),29));
movefile(partial,'outputs/sst_1982_2023_calendar2020.mat','f');
end
