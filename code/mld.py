from calendar import monthrange
from datetime import date
from pathlib import Path
import os, sys
import numpy as np
from netCDF4 import Dataset, num2date
from scipy.io import netcdf_file

access = Path('/g/data/cj50/access-om2/raw-output/access-om2-01/01deg_jra55v140_iaf')
bran = Path('/g/data/gb6/BRAN/BRAN2020/daily')

def bracket(values, target):
    order = np.argsort(values)
    v = values[order]
    assert np.all(np.diff(v)>0)
    lo = np.clip(np.searchsorted(v,target,side='right')-1,0,len(v)-2)
    return order[lo], order[lo+1], (target-v[lo])/(v[lo+1]-v[lo])

def extract(idx):
    y,mo=1982+idx//12,1+idx%12
    out=Path(f'daily/mld_{y}{mo:02d}.nc')
    if out.exists(): return
    if y<1993:
        quarter=1+3*((mo-1)//3)
        sub=4*(y-1958)+(quarter-1)//3
        src=access/f'output{sub:03d}'/'ocean'/f'ocean-2d-mld-1-daily-mean-ym_{y}_{quarter:02d}.nc'
        tv='time'
    else:
        src=bran/f'ocean_mld_{y}_{mo:02d}.nc';tv='Time'
    with Dataset(src) as ds:
        t=ds[tv]; dates=num2date(t[:],t.units,calendar=getattr(t,'calendar','standard'))
        times=[i for i,d in enumerate(dates) if d.year==y and d.month==mo]
        assert [dates[i].day for i in times]==list(range(1,1+monthrange(y,mo)[1])),(src,dates[0],dates[-1])
        lx=np.arange(360)+.5; ly=np.arange(180)-89.5
        x0,x1,wx=bracket(ds['xt_ocean'][:].data%360,lx)
        y0,y1,wy=bracket(ds['yt_ocean'][:].data,ly)
        tmp=out.with_suffix('.tmp')
        with netcdf_file(tmp,'w') as f:
            for d,vec in [('time',[(date(y,mo,dates[i].day)-date(1900,1,1)).days for i in times]),('lat',ly),('lon',lx)]:
                f.createDimension(d,len(vec));c=f.createVariable(d,'d',(d,));c[:]=vec
                if d=='time':c.units='days since 1900-01-01'
            m=f.createVariable('mld','f',('time','lat','lon'));m.units='m';m.source=str(src)
            for j,i in enumerate(times):
                g=np.ma.filled(ds['mld'][i],np.nan)
                r0=g[np.ix_(y0,x0)]*(1-wx)+g[np.ix_(y0,x1)]*wx
                r1=g[np.ix_(y1,x0)]*(1-wx)+g[np.ix_(y1,x1)]*wx
                r=r0*(1-wy[:,None])+r1*wy[:,None]
                if y>=1993:r[np.abs(ly)>=74.95]=np.nan
                assert np.isfinite(r).sum()>20000
                m[j]=r
        tmp.replace(out)
if __name__=='__main__':
    for i in map(int,sys.argv[1:]): extract(i)
