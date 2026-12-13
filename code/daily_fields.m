function daily_fields(idx,group)

%% Daily data
y=1982+floor(idx/12);
m=mod(idx,12)+1;
days=datenum(y,m,1):datenum(y,m+1,1)-1;
lon=(.5:359.5)';
lat=(-89.5:89.5)';
file=sprintf('daily/%s_%04d%02d.nc',group,y,m);
if isfile(file),return,end
tmp=[tempname('daily') '.nc'];
nccreate(tmp,'lon','Dimensions',{'lon',360},'Format','classic')
nccreate(tmp,'lat','Dimensions',{'lat',180})
nccreate(tmp,'time','Dimensions',{'time',length(days)})
ncwrite(tmp,'lon',lon)
ncwrite(tmp,'lat',lat)
ncwrite(tmp,'time',days(:)-datenum(1900,1,1))
ncwriteatt(tmp,'time','units','days since 1900-01-01')
dims={'lon',360,'lat',180,'time',length(days)};

%% ERA5
if strcmp(group,'era')
    keys={'sensible','latent','shortwave','longwave','sp','temp2m','cloud','u10','v10'};
    folder={'msshf','mslhf','msnswrf','msnlwrf','sp','2t','tcc','10u','10v'};
    vars={'msshf','mslhf','msnswrf','msnlwrf','sp','t2m','tcc','u10','v10'};
    root='/g/data/rt52/era5/single-levels/reanalysis';
    for i=1:numel(keys)
        name=sprintf('%s_era5_oper_sfc_%04d%02d01-*.nc',folder{i},y,m);
        f=dir(fullfile(root,folder{i},num2str(y),name));
        assert(numel(f)==1,'Check ERA5 file %s',name)
        a=era_daily(fullfile(f.folder,f.name),vars{i},lon,lat,days);
        key=keys{i};
        if strcmp(key,'u10')
            u10=a;
            continue
        elseif strcmp(key,'v10')
            key='wind_speed';
            a=single(hypot(double(u10),double(a)));
        end
        nccreate(tmp,key,'Dimensions',dims,'Datatype','single')
        ncwrite(tmp,key,a)
    end
    ncwriteatt(tmp,'wind_speed','units','m s-1')
    ncwriteatt(tmp,'wind_speed','long_name','Magnitude of the daily mean ERA5 10 m wind vector')

%% Mixed layer depth
elseif strcmp(group,'mld')
    if y<1993
        q=1+3*floor((m-1)/3);
        sub=4*(y-1958)+(q-1)/3;
        root='/g/data/cj50/access-om2/raw-output/access-om2-01/01deg_jra55v140_iaf';
        src=fullfile(root,sprintf('output%03d/ocean/ocean-2d-mld-1-daily-mean-ym_%d_%02d.nc',sub,y,q));
        tv='time';
    else
        src=sprintf('/g/data/gb6/BRAN/BRAN2020/daily/ocean_mld_%d_%02d.nc',y,m);
        tv='Time';
    end
    a=mld_daily(src,tv,lon,lat,days);
    nccreate(tmp,'mld','Dimensions',dims,'Datatype','single')
    ncwrite(tmp,'mld',a)
    ncwriteatt(tmp,'mld','units','m')
    ncwriteatt(tmp,'mld','source',src)
else
    error('Unknown field group')
end
movefile(tmp,file,'f')
end

function a=era_daily(src,key,lon,lat,days)
x=mod(double(ncread(src,'longitude')),360);
y=double(ncread(src,'latitude'));
t=double(ncread(src,'time'));
assert(isequal(t(:)',(days(1)-datenum(1900,1,1))*24+(0:24*numel(days)-1)))
[~,ix]=ismember(lon,x);
[~,iy]=ismember(lat,y);
assert(all(ix>0) && all(iy>0))
info=ncinfo(src,key);
assert(strcmp(info.Datatype,'int16') && isequal(info.Size,[numel(x) numel(y) numel(t)]))
step=24;
if ~isempty(info.ChunkSize)
    step=info.ChunkSize(3);
    if step<24,step=step*floor(24/step);end
end

%% Average the 24 packed hourly values before applying the scale factor
id=netcdf.open(src,'NOWRITE');
close_file=onCleanup(@()netcdf.close(id));
v=netcdf.inqVarID(id,key);
scale=double(netcdf.getAtt(id,v,'scale_factor'));
offset=double(netcdf.getAtt(id,v,'add_offset'));
fill=netcdf.getAtt(id,v,'_FillValue');
a=zeros(numel(lon),numel(lat),numel(days));
for i=1:step:numel(t)
    j=min(i+step-1,numel(t));
    raw=netcdf.getVar(id,v,[0 0 i-1],[numel(x) numel(y) j-i+1]);
    raw=raw(ix,iy,:);
    assert(~any(raw(:)==fill))
    for h=i:j
        d=ceil(h/24);
        a(:,:,d)=a(:,:,d)+double(raw(:,:,h-i+1));
    end
end
a=single(a.*(scale/24)+offset);
end

function a=mld_daily(src,tv,lon,lat,days)
units=ncreadatt(src,tv,'units');
origin=sscanf(units,'days since %d-%d-%d',3);
assert(numel(origin)==3)
t=floor(double(ncread(src,tv)))+datenum(origin(1),origin(2),origin(3));
ix=find(t>=days(1) & t<=days(end));
assert(isequal(t(ix(:))',days))
[x0,x1,wx]=bracket(mod(double(ncread(src,'xt_ocean')),360),lon);
[y0,y1,wy]=bracket(double(ncread(src,'yt_ocean')),lat);
wy=wy';
a=nan(numel(lon),numel(lat),numel(days),'single');
for j=1:numel(ix)
    g=double(ncread(src,'mld',[1 1 ix(j)],[Inf Inf 1]));
    g(g<0 | g>1e6)=NaN;
    v0=g(x0,y0).*(1-wx)+g(x1,y0).*wx;
    v1=g(x0,y1).*(1-wx)+g(x1,y1).*wx;
    r=v0.*(1-wy)+v1.*wy;
    if strcmp(tv,'Time'),r(:,abs(lat)>=74.95)=NaN;end
    assert(nnz(isfinite(r))>20000)
    a(:,:,j)=single(r);
end
end

function [i0,i1,w]=bracket(x,target)
[x,order]=sort(x(:));
assert(all(diff(x)>0))
i=sum(x<=target(:)',1)';
i=max(1,min(i,numel(x)-1));
i0=order(i);
i1=order(i+1);
w=(target(:)-x(i))./(x(i+1)-x(i));
end
