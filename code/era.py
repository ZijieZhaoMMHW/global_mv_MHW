from calendar import monthrange
from datetime import date
from pathlib import Path
import os
import subprocess
import sys
import numpy as np
from scipy.io import netcdf_file

era = Path('/g/data/rt52/era5/single-levels/reanalysis')
archive = Path('code')
fields = {'sensible': ('msshf','msshf'), 'latent': ('mslhf','mslhf'),
          'shortwave': ('msnswrf','msnswrf'), 'longwave': ('msnlwrf','msnlwrf'),
          'sp': ('sp','sp'), 'temp2m': ('2t','t2m'), 'cloud': ('tcc','tcc'),
          'u10': ('10u','u10'), 'v10': ('10v','v10')}
def month(year, mo):
    stamp = f'{year}{mo:02d}'
    out = Path('daily') / f'era_{stamp}.nc'
    if out.exists():
        return
    nd = monthrange(year,mo)[1]
    hour = (date(year,mo,1) - date(1900,1,1)).days * 24
    tmp = Path(os.environ['PBS_JOBFS']) / 'field.bin'
    part = out.with_suffix('.tmp')
    wind = {}
    with netcdf_file(part,'w',version=2) as nc:
        for dim,n in [('time',nd),('lat',180),('lon',360)]:
            nc.createDimension(dim,n)
        for dim,vals in [('time',np.arange(nd)+hour//24),('lat',np.arange(180)-89.5),('lon',np.arange(360)+.5)]:
            c=nc.createVariable(dim,'d',(dim,)); c[:] = vals
            if dim=='time': c.units='days since 1900-01-01'
        for key,(slug,var) in fields.items():
            src, = (era/slug/str(year)).glob(f'{slug}_era5_oper_sfc_{stamp}01-*.nc')
            subprocess.run([archive/'monthly_mean',src,var,str(hour),str(nd),tmp],check=True)
            a=np.fromfile(tmp,np.float32).reshape(nd,180,360)
            assert a.shape==(nd,180,360) and np.isfinite(a).all()
            if key in ('u10','v10'):
                wind[key] = a
            else:
                nc.createVariable(key,'f',('time','lat','lon'))[:] = a
        ws = nc.createVariable('wind_speed','f',('time','lat','lon'))
        ws.units='m s-1'; ws.long_name='Magnitude of the daily mean ERA5 10 m wind vector'
        ws[:] = np.hypot(wind['u10'],wind['v10'])
    part.replace(out)
    print(out,flush=True)
for idx in map(int,sys.argv[1:]):
    month(1982+idx//12,1+idx%12)
