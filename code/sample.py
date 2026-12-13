"""Calendar-day climatology and area-averaged daily features in the tracked footprint."""
from pathlib import Path
from calendar import monthrange
from datetime import date
import sys
import numpy as np
from scipy.io import loadmat, savemat, netcdf_file
from netCDF4 import Dataset

def sample(mo, group):
    names={'era':['sp','temp2m','cloud','wind_speed','latent','sensible','shortwave','longwave'],'mld':['mld']}[group]
    maxday=monthrange(2000,mo)[1]
    shape=(maxday,180,360)
    sums={k:np.zeros(shape) for k in names}
    cnt={k:np.zeros(shape,np.uint8) for k in names}
    for year in range(1982,2024):
        with Dataset(f'daily/{group}_{year}{mo:02d}.nc') as f:
            day=np.asarray(f['time'][:]); assert day[0]==(date(year,mo,1)-date(1900,1,1)).days and np.all(np.diff(day)==1)
            for key in names:
                a=np.asarray(f[key][:]); nd=len(a); valid=np.isfinite(a)
                sums[key][:nd]+=np.where(valid,a,0);cnt[key][:nd]+=valid
    with np.errstate(invalid='ignore'):
        clim={k:sums[k]/cnt[k] for k in names}
    del sums,cnt
    with netcdf_file(f'fields/clim_{group}_{mo:02d}.nc','w') as nc:
        for dim,size in [('doy_in_month',maxday),('lat',180),('lon',360)]:nc.createDimension(dim,size)
        for key in names: nc.createVariable(key,'f',('doy_in_month','lat','lon'))[:]=clim[key]
    area=loadmat('inputs/area_used.mat')['area_used'].T.ravel()
    for year in range(1982,2024):
        pix=loadmat(f'metrics/pixels_{year}{mo:02d}.mat')
        rows=pix['rows'];cells=pix['pix'].ravel().astype(int)-1
        starts=np.r_[0,np.cumsum(rows[:,3].astype(int)[:-1])];weights=area[cells];den=np.add.reduceat(weights,starts)
        days=np.repeat(rows[:,2].astype(int)-1,rows[:,3].astype(int)); loc=cells+64800*days
        features={}
        with Dataset(f'daily/{group}_{year}{mo:02d}.nc') as f:
            for key in names:
                selected=np.asarray(f[key][:]).ravel()[loc]
                anomaly=selected-clim[key].ravel()[loc]
                def avg(v):
                    return np.add.reduceat(np.where(np.isfinite(v),weights*v,0),starts)/den
                features[key]=avg(anomaly)
                if key=='sp':features['sp_abs']=avg(selected)
                if key=='mld':features['valid_fraction']=avg(np.isfinite(anomaly))
        dest=Path(f'metrics/ts_{group}_{year}{mo:02d}.mat');part=dest.with_suffix('.tmp')
        savemat(str(part),dict(rows=rows[:,0:2],**features),appendmat=False);part.replace(dest)
if __name__=='__main__':sample(int(sys.argv[1]),sys.argv[2])
