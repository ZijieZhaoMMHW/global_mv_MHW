from pathlib import Path
import numpy as np
from scipy.io import loadmat, savemat

p = Path('metrics')
radius = np.zeros(loadmat(p/'index.mat')['nd'].size)
for f in sorted(p.glob('pixels_*.mat')):
    a = loadmat(f)
    r = a['rows']
    px = a['pix'].ravel().astype(int)-1
    c = np.repeat(r[:, 4:6], r[:, 3].astype(int), axis=0)
    lat = px//360-89.5
    lon = px%360+.5
    x = ((lon-c[:, 0]+180)%360-180)*np.cos(np.deg2rad((c[:, 1]+lat)/2))
    y = lat-c[:, 1]
    dist = 6371*np.pi/180*np.hypot(x, y)
    st = np.r_[0, np.cumsum(r[:-1, 3].astype(int))]
    np.maximum.at(radius, r[:, 0].astype(int)-1, np.maximum.reduceat(dist, st))

assert np.all(radius>0)
savemat(p/'radius_projected.mat', dict(radius=radius))
