function [center_s,lon_here]=spn_center(lon_here,lat_here)

lon_here=lon_here(1)+mod(lon_here-lon_here(1)+180,360)-180;
center_s=[mod(mean(lon_here),360),mean(lat_here)];
end
