function [mask,valid]=smooth_grid(mhw_ts,temp,domain,clim_ok,grids)

valid=domain & clim_ok & isfinite(temp);
mask=false(size(valid));
for i=1:size(valid,3)
    ocean_idx=valid(:,:,i);
    snaps=double(isfinite(mhw_ts(:,:,i)));
    snaps(~ocean_idx)=nan;
    data_re=convzz(snaps,grids,ocean_idx);
    mask(:,:,i)=data_re>=0.5;
end
end
