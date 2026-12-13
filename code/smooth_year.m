function smooth_year(y)

%% Daily snapshots
load('metrics/domain.mat','domain','clim_ok','grids','doy','time')
raw=matfile('outputs/MHW_noaa_1982_2023_calendar2020.mat');
sst=matfile('outputs/sst_1982_2023_calendar2020.mat');
idx=find(time>=datenum(y,1,1) & time<datenum(y+1,1,1));
mask=false(360,180,numel(idx));
valid=mask;

%% Smooth
for i=1:16:length(idx)
    j=i:min(i+15,length(idx));
    days=idx(j);
    if y<2019
        temp=ncread(getenv('SST_NC'),'temperature',[1 1 days(1)],[360 180 numel(days)]);
    else
        temp=sst.sst_full(:,:,days);
    end
    [mask(:,:,j),valid(:,:,j)]=smooth_grid(raw.mhw_ts(:,:,days),temp,domain,clim_ok(:,:,doy(days)),grids);
end
assert(~any(mask(:) & ~valid(:)))
save(sprintf('annual/smooth_%d.mat',y),'idx','y','mask','valid','-v7')
end
