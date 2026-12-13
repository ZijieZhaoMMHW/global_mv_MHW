function sample_month(m,recluster)

%% Daily climatologies
keys={'sp','temp2m','cloud','wind_speed','latent','sensible','shortwave','longwave'};
sample_fields(m,'era',keys)
clim=single(daily_clim(m,'mld','mld',1993));
save(sprintf('fields/bran_mld_clim_%02d.mat',m),'clim','-v7')
if recluster
    sample_fields(m,'mld',{'mld'})
end
end

function sample_fields(m,group,keys)
load('inputs/area_used.mat','area_used')
n=eomday(2000,m);
file=sprintf('fields/clim_%s_%02d.nc',group,m);
tmp=[tempname('fields') '.nc'];
dims={'lon',360,'lat',180,'doy_in_month',n};
for j=1:length(keys)
    key=keys{j};
    clim.(key)=daily_clim(m,group,key,1982);
    nccreate(tmp,key,'Dimensions',dims,'Datatype','single','Format','classic')
    ncwrite(tmp,key,single(clim.(key)))
end
movefile(tmp,file,'f')

%% Area averages over the daily footprint
for y=1982:2023
    stamp=sprintf('%04d%02d',y,m);
    load(['metrics/pixels_' stamp '.mat'],'pix','rows')
    data=struct('rows',rows(:,1:2));
    cells=double(pix(:));
    id=repelem((1:size(rows,1))',rows(:,4));
    loc=cells+numel(area_used)*(rows(id,3)-1);
    area=area_used(cells);
    denom=accumarray(id,area);
    for j=1:length(keys)
        key=keys{j};
        a=double(ncread(['daily/' group '_' stamp '.nc'],key));
        value=a(loc);
        anom=value-clim.(key)(loc);
        ok=isfinite(anom);
        anom(~ok)=0;
        data.(key)=(accumarray(id,area.*anom)./denom)';
        if strcmp(key,'sp')
            value(~isfinite(value))=0;
            data.sp_abs=(accumarray(id,area.*value)./denom)';
        elseif strcmp(key,'mld')
            data.valid_fraction=(accumarray(id,area.*ok)./denom)';
        end
    end
    save(['metrics/ts_' group '_' stamp '.mat'],'-struct','data','-v7')
end
end

function clim=daily_clim(m,group,key,first)
total=zeros(360,180,eomday(2000,m));
count=zeros(size(total));
for y=first:2023
    src=sprintf('daily/%s_%04d%02d.nc',group,y,m);
    d=1:eomday(y,m);
    time=double(ncread(src,'time'));
    assert(isequal(time(:)',datenum(y,m,1)-datenum(1900,1,1)+d-1))
    a=double(ncread(src,key));
    ok=isfinite(a);
    a(~ok)=0;
    total(:,:,d)=total(:,:,d)+a;
    count(:,:,d)=count(:,:,d)+ok;
end
clim=total./count;
end
