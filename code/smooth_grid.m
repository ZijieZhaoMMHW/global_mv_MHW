function [mask,valid]=smooth_grid(mhw_ts,temp,domain,clim_ok,W)

valid=domain & clim_ok & isfinite(temp);
active=isfinite(mhw_ts) & valid;
n=numel(domain);
voters=W*double(reshape(valid,n,[]));
yes=W*double(reshape(active,n,[]));
mask=valid & reshape(2*yes>=voters & voters>0,size(valid));
end
