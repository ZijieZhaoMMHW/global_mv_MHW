function prepare_domain

%% Ocean grid
raw=matfile('outputs/MHW_noaa_1982_2023_calendar2020.mat');
lon=raw.lon;
lat=raw.lat;
time=raw.time;
load('inputs/ocean_idx.mat','ocean_idx')
load('inputs/ice_mask.mat','ice')
load('inputs/land_centres.mat','land')
clim_ok=isfinite(raw.mclim) & isfinite(raw.m90);
domain=logical(ocean_idx) & isfinite(ice) & ~land & any(clim_ok,3);
assert(nnz(domain)==29067)
v=datevec(time);
v(:,1)=2000;
doy=day(datetime(v),'dayofyear');

%% 5 degree smoothing
grids=grid_nearby_index(lon,lat,2.5);
centers=find(domain);
neighbors=grids(centers);
counts=cellfun(@numel,neighbors);
n=numel(domain);
W=sparse(repelem(centers,counts),vertcat(neighbors{:}),1,n,n);
save('metrics/domain.mat','domain','clim_ok','doy','time','lon','lat','W','-v7.3')
end
