function project_month(idx)

%% SST
y=1982+floor(idx/12);
mo=mod(idx,12)+1;
stamp=sprintf('%04d%02d',y,mo);
target=['composites/stages_' stamp '.mat'];
sst=matfile('outputs/sst_1982_2023_calendar2020.mat');
det=matfile('outputs/MHW_noaa_1982_2023_calendar2020.mat');
days=datenum(y,mo,1):datenum(y,mo+1,1)-1;
first=datenum(1982,1,1);
last=datenum(2023,12,31);
pad=max(first,days(1)-2):min(last,days(end)+2);
dv=datevec(pad);
dv(:,1)=2000;
doy=day(datetime(dv),'dayofyear');
cl=det.mclim;
an=sst.sst_full(:,:,pad-first+1)-cl(:,:,doy);
[~,pos]=ismember(days,pad);
fields=nan(360,180,numel(days),12,'single');
fields(:,:,:,1)=an(:,:,pos);

for d=1:numel(days)
    j=pos(d);
    if j==1
        dd=1.5*(an(:,:,2)-an(:,:,1))-.5*(an(:,:,3)-an(:,:,2));
    elseif j==numel(pad)
        dd=1.5*(an(:,:,end)-an(:,:,end-1))-.5*(an(:,:,end-1)-an(:,:,end-2));
    else
        dd=.5*(an(:,:,j+1)-an(:,:,j-1));
    end
    fields(:,:,d,7)=dd;
end

%% ERA5 and BRAN2020
in=['daily/era_' stamp '.nc'];
ce=sprintf('fields/clim_era_%02d.nc',mo);
keys={'latent','sensible','shortwave','longwave','sp','temp2m','cloud','wind_speed'};
cols=[3 4 5 6 8 9 10 12];
for j=1:length(keys)
    a=ncread(in,keys{j});
    if j~=5
        b=ncread(ce,keys{j});
        a=a-b(:,:,1:numel(days));
    end
    fields(:,:,:,cols(j))=a;
end
fields(:,:,:,2)=sum(fields(:,:,:,3:6),4);
fields(:,:,:,8)=fields(:,:,:,8)/100;
fields(:,:,:,10)=fields(:,:,:,10)*100;
if y>=1993
    b=load(sprintf('fields/bran_mld_clim_%02d.mat',mo),'clim');
    fields(:,:,:,11)=ncread(['daily/mld_' stamp '.nc'],'mld')-b.clim(:,:,1:numel(days));
end

%% Lifecycle
load(['metrics/pixels_' stamp '.mat'],'rows')
load('metrics/radius_projected.mat','radius')
[lo,hi]=spn_stage(rows(:,7));
use=any(rows(:,2)==lo | rows(:,2)==hi,2);
r=rows(use,:);
event=r(:,1);
eventday=r(:,2);

%% SPN
lon_used=.5:359.5;
lat_used=-89.5:89.5;
tracks=struct('day',{},'center_s',{},'radius_s',{});
for i=1:size(r,1)
    tracks(i).day=r(i,3);
    tracks(i).center_s=r(i,5:6);
    tracks(i).radius_s=radius(event(i));
end
[~,sst_sp]=spn(tracks,lon_used,lat_used,fields,1,2,50,'none',223);
maps=nan(50,50,12,size(r,1),'single');
for i=1:length(sst_sp)
    maps(:,:,:,i)=single(sst_sp{i});
end
parts=struct('event',event,'eventday',eventday);
for j=1:12
    parts.(sprintf('v%02d',j))=reshape(maps(:,:,j,:),50,50,[]);
end
tmp=[target '.part.mat'];
save(tmp,'-struct','parts','-v7');
movefile(tmp,target,'f');
end
