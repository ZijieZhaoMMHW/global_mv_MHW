from calendar import monthrange
from scipy.io import savemat
from netCDF4 import Dataset
import numpy as np
import sys

m = int(sys.argv[1])
n = monthrange(2000,m)[1]
total = np.zeros((n,180,360))
count = np.zeros(total.shape,np.uint8)
for y in range(1993,2024):
    with Dataset(f'daily/mld_{y}{m:02d}.nc') as f:
        a = np.array(f['mld'][:])
    ok = np.isfinite(a)
    total[:len(a)] += np.where(ok,a,0)
    count[:len(a)] += ok

with np.errstate(invalid='ignore'):
    v = (total/count).astype(np.float32)
savemat(f'fields/bran_mld_clim_{m:02d}.mat',dict(clim=v.T))
