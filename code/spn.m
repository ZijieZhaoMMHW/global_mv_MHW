function maps=spn(data,lon,lat,c,radius,px,py)

%% Projection
R=2*radius;
y=deg2rad(lat-c(2))*6371;
x=deg2rad(mod(lon-c(1)+180,360)-180).*cosd((lat+c(2))/2)*6371;
ids=find(x.^2+y.^2<=(R+223)^2);
maps=nan(size(px,1),size(px,2),size(data,2),'single');
if numel(ids)<3
    return
end

%% Spatial interpolation
F=scatteredInterpolant(x(ids),y(ids),double(data(ids,1)),'linear','none');
for j=1:size(data,2)
    vals=double(data(ids,j));
    if ~any(isfinite(vals))
        continue
    end
    F.Values=vals;
    maps(:,:,j)=single(F(R*px,R*py));
end
end
