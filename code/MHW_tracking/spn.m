function [radius_s,sst_sp,sst_spn_full,x_full,y_full]=spn(tracks,lon_used,lat_used,data_anom,norm_flag,radius_factor,res,extrap_method,buffer_km)
% MHW_tracking spn.m, adapted 2026-12-12 for monthly fields and a source buffer.
% [radius_s,tracks_line]=spn(tracks,lon_used,lat_used) returns the geometry only.

[lat2,lon2]=meshgrid(double(lat_used),double(lon_used));
ntrack=numel(tracks);
radius_s=NaN(ntrack,1);
sst_sp=cell(ntrack,1);
sst_spn_full=[];
if nargin==3
    x_full=[];
    y_full=[];
    for i=1:ntrack
        [radius_s(i),sst_sp{i}]=track_geometry(tracks(i),lon2,lat2);
    end
    return
end

if nargin<6 || isempty(radius_factor)
    radius_factor=1;
end
if nargin<7 || isempty(res)
    res=100;
end
if nargin<8 || isempty(extrap_method)
    extrap_method='linear';
end
if nargin<9 || isempty(buffer_km)
    buffer_km=0;
end
validateattributes(radius_factor,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(res,{'numeric'},{'scalar','real','finite','integer','>=',4});
validateattributes(buffer_km,{'numeric'},{'scalar','real','finite','nonnegative'});
if ~((ischar(extrap_method) && isrow(extrap_method)) || ...
        (isstring(extrap_method) && isscalar(extrap_method)))
    error('spn:ExtrapMethod','Use ''none'' or ''linear'' for extrap_method.');
end
extrap_method=lower(char(extrap_method));
if ~ismember(extrap_method,{'none','linear'})
    error('spn:ExtrapMethod','Use ''none'' or ''linear'' for extrap_method.');
end

%% Grid
res=double(res);
radius_factor=double(radius_factor);
if size(data_anom,1)~=size(lon2,1) || size(data_anom,2)~=size(lon2,2)
    error('spn:GridSize','The first two data dimensions must match lon_used and lat_used.');
end
[radius_angle,radius_range]=meshgrid(linspace(0,2*pi,res),linspace(0,1,res));
x_full=radius_range.*sin(radius_angle);
y_full=radius_range.*cos(radius_angle);

%% Monthly fields with full-lifetime radii
if isfield(tracks,'center_s') && isfield(tracks,'radius_s')
    assert(norm_flag==1 && buffer_km>0 && nargout<=2)
    for i=1:ntrack
        radius_s(i)=tracks(i).radius_s;
        c=tracks(i).center_s;
        j=tracks(i).day;
        data=reshape(data_anom(:,:,j,:),numel(lon2),[]);
        sst_sp{i}=spatial_field(lon2,lat2,c,radius_factor*radius_s(i),...
            x_full,y_full,data,extrap_method,buffer_km);
    end
    return
end

%% Daily centers and maximum radius
sst_spn_full=NaN(res,res,5,ntrack);
if ntrack==0
    return
end
t_min=min(cellfun(@min,{tracks.day}));
for i=1:ntrack
    t_here=double(tracks(i).day(:))-double(t_min)+1;
    xloc=tracks(i).xloc;
    yloc=tracks(i).yloc;
    nd=length(t_here);
    [radius_s(i),center_s]=track_geometry(tracks(i),lon2,lat2);
    radius_here=radius_factor*radius_s(i);
    x_here=radius_here*x_full;
    y_here=radius_here*y_full;

    %% Spatial normalization
    sst_s=NaN(res,res,nd);
    for j=1:nd
        mhw_here=data_anom(:,:,t_here(j),1);
        idx_here=sub2ind(size(lon2),xloc{j}(:),yloc{j}(:));
        if radius_here==0
            sst_s(:,:,j)=double(mhw_here(idx_here(1)));
            continue
        end
        [sst_b_here,lond,latd]=spatial_field(lon2,lat2,center_s(j,:),radius_here,...
            x_full,y_full,mhw_here(:),extrap_method,buffer_km);
        if norm_flag==0
            lon2k=lond(idx_here);
            lat2k=latd(idx_here);
            k=1:numel(lon2k);
            if numel(k)>=3 && rank([lon2k-lon2k(1),lat2k-lat2k(1)])==2
                k=boundary(lon2k,lat2k,1);
                if isempty(k)
                    k=1:numel(lon2k);
                end
            end
            in=inpolygon(x_here,y_here,lon2k(k),lat2k(k));
            sst_b_here(~in)=0;
        end
        sst_s(:,:,j)=sst_b_here;
    end
    sst_sp{i}=sst_s;

    %% Temporal normalization
    [lo,hi,w]=spn_stage(nd);
    for k=1:length(w)
        if lo(k)==hi(k)
            sst_spn_full(:,:,k,i)=sst_s(:,:,lo(k));
        else
            sst_spn_full(:,:,k,i)=(1-w(k))*sst_s(:,:,lo(k))+w(k)*sst_s(:,:,hi(k));
        end
    end
end
end

function [radius_s,center_s]=track_geometry(track,lon2,lat2)
xloc=track.xloc;
yloc=track.yloc;
nd=numel(track.day);
center_s=NaN(nd,2);
radius_sp=NaN(nd,1);
for j=1:nd
    idx_here=sub2ind(size(lon2),xloc{j}(:),yloc{j}(:));
    lat_here=lat2(idx_here);
    [center_s(j,:),lon_here]=spn_center(lon2(idx_here),lat_here);
    [lond,latd]=geodist(center_s(j,2),lat_here,center_s(j,1),lon_here);
    radius_sp(j)=max(hypot(lond,latd));
end
radius_s=max(radius_sp);
end

function [maps,lond,latd]=spatial_field(lon2,lat2,c,R,x_full,y_full,data,extrap_method,buffer_km)
x_here=R*x_full;
y_here=R*y_full;
if buffer_km==0
    [lond,latd]=geodist(c(2),lat2,c(1),lon2);
    ids=find(abs(lond)<=R & abs(latd)<=R);
    in=inpolygon(lond(ids),latd(ids),x_here(end,:),y_here(end,:));
    ids=ids(in);
else
    % Keep the paper's multiplication order for the Delaunay triangulation.
    latd=deg2rad(lat2-c(2))*6371;
    lond=deg2rad(mod(lon2-c(1)+180,360)-180).*cosd((lat2+c(2))/2)*6371;
    ids=find(lond.^2+latd.^2<=(R+buffer_km)^2);
end
maps=NaN(size(x_full,1),size(x_full,2),size(data,2));
points=[lond(ids),latd(ids)];
if size(points,1)<3 || rank(points-points(1,:))<2
    return
end
F=scatteredInterpolant(lond(ids),latd(ids),double(data(ids,1)),'linear',extrap_method);
for j=1:size(data,2)
    if buffer_km>0
        vals=double(data(ids,j));
        if ~any(isfinite(vals)),continue,end
        F.Values=vals;
    end
    maps(:,:,j)=F(x_here,y_here);
end
end

function [x,y]=geodist(lat1,lat2,lon1,lon2)
radius=6371;
deltaLon=mod(lon2-lon1+180,360)-180;
x=radius*deg2rad(deltaLon).*cosd((lat1+lat2)/2);
y=radius*deg2rad(lat2-lat1);
end
