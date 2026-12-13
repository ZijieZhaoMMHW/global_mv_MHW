# Tracking and normalizing marine heatwaves

Here we provide the MATLAB codes used to detect, track and normalize marine heatwaves (MHWs) over the global ocean during 1982–2023.

## [code](code)

- `fix_sst.m`, `extend_sst.m` - Correct the dates of OISST in 2020 and extend the record to 2023.
- `detects.m`, `detect_fixed.m` - Detect MHWs at individual grid cells. The latter uses the existing climatology and threshold.
- `detect_tile.m`, `assemble.m` - Process and combine the longitude bands.
- `prepare_domain.m`, `smooth_grid.m`, `smooth_year.m`, `track_mhw.m` - Select ocean grid cells, smooth daily MHW snapshots and track the events.
- `daily_fields.m` - Calculate daily means from ERA5 and interpolate mixed layer depth from ACCESS-OM2 and BRAN2020.
- `footprints.m` - Save daily MHW footprints. Use `[radius,tracks_line]=spn(tracks,lon,lat)` for the maximum radius and daily centers of each track.
- `sample_month.m` - Calculate daily climatologies and area averages over each MHW.
- `cluster_mhw.m`, `paper_types.m` - Repeat the clustering or use the five MHW types in the paper (default).
- `project_month.m`, `reduce_spatial.m`, `check_paper.m` - Normalize the fields, composite them and check the results.

## [code/MHW_tracking](code/MHW_tracking)

- `grid_nearby_index.m`, `convzz.m` - Find nearby grid cells and smooth the snapshots.
- `mhwtrack.m` - Track spatially contiguous MHWs.
- `spn.m`, `spn_center.m`, `spn_stage.m` - Normalize MHWs in space and time using daily centers and five stages.

## [inputs](inputs)

- `ocean_idx.mat`, `land_centres.mat`, `ice_mask.mat` - Ocean, land and sea ice masks.
- `area_used.mat`, `paper_types.mat` - Grid cell areas and MHW types.

## [sh](sh)

- `config.sh`, `upload.sh` - Set the paths and upload the codes to Gadi.
- `submit.sh`, `run.sh` - Submit and run the PBS jobs.

## An example of using `spn.m`

Here we use the 2015–2016 Tasman Sea MHW as an example. Save the three files below from [MHW_tracking/data](https://github.com/ZijieZhaoMMHW/MHW_tracking/tree/main/data) in a folder named `data` in this repo.

```matlab
addpath(fullfile('code','MHW_tracking'))
load(fullfile('data','tracks_tas.mat'))
load(fullfile('data','lonlat_used.mat'))
load(fullfile('data','data_anom.mat'))

[radius_s,sst_sp,sst_spn_full,x_full,y_full]=spn(tracks,lon_used,lat_used,...
    data_anom,1,2,50,'none',223);

% SST anomalies halfway through the event
pcolor(x_full,y_full,sst_spn_full(:,:,3,1))
shading interp
axis equal tight
colorbar
```

Here R is the maximum radius of the MHW over its lifetime. We use grid cells out to 2R + 223 km to interpolate SST anomalies within 2R without extrapolation.
