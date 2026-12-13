# Marine heatwaves | 1982–2023

论文采用 1° OISST，360 × 180，15,340 天，8,565 条轨迹。主程序在 `code/`，Gadi 入口在 `sh/`。所有路径从代码包根目录起算。

## 运行

在本机解压，进入代码包目录。执行 `bash sh/upload.sh` 会通过 ssh gadi 和 scp 上传到新目录，并打印登录和预览命令。上传不会提交作业。

在 Gadi 的代码目录内选择一条命令。

| 命令 | 工作范围 | 默认作业数 |
|---|---|---:|
| `bash sh/submit.sh all --dry-run` | 只列出任务和依赖，不检查输入或提交 | 0 |
| `bash sh/submit.sh all` | 检测更新、平滑、追踪、SPN 及合成 | 223 |
| `bash sh/submit.sh track` | 跑到追踪结束 | 57 |
| `bash sh/submit.sh spn` | 读取已保存的检测与轨迹，仅做 SPN 及合成 | 167 |

每次提交新建独立的 `RUN` 目录。第一项作业以 hold 状态提交，所有依赖登记后由脚本执行 qrls。若提交中断，先检查 `RUN/logs/jobs.txt` 和 qstat 中的作业状态。作业采用 afterok 依赖。上游失败时，下游不会继续计算。

## 输入与配置

在 `sh/config.sh` 里调整路径。默认项目为 ng72，输出目录位于 `/scratch/v45/zz6006/MHW_core_runs/`。运行环境沿用 Gadi MATLAB R2023b、Image Processing Toolbox、Statistics and Machine Learning Toolbox，以及带 NumPy、SciPy、netCDF4 的 Python 3.11。

| 输入 | 默认来源 |
|---|---|
| 原始格点检测、mclim、m90 | `$SOURCE/inputs/MHW_noaa_full.mat` |
| 2020 年日期已修正并延长到 2023 年的 SST | `$SOURCE/outputs/sst_1982_2023_calendar2020.mat` |
| 1982–2018 年逐日 SST 有效性 | `$SST_NC` 中的 temperature |
| ERA5 和 MLD 日值 | `$PAPER/fields/era_YYYYMM.nc` 和 `mld_YYYYMM.nc` |
| 仅运行 spn 时的格点检测和轨迹 | `$SOURCE/outputs/` 下的 MHW_noaa 和 tracks_oisst 两个 1982_2023_calendar2020.mat 文件 |
| 陆地、海洋、海冰、面积及论文分型 | 包内 `inputs/` |

大型数据保留在 Gadi。scratch 归档若已迁移，需要相应修改路径。默认使用 `mo_oisst_calendar2020` 和 `mo_paper_8565` 两个项目目录。可选开关可以一起用。

- `REBUILD_SST=1 bash sh/submit.sh all` 从旧 SST、2020 年参考日和 2023 年逐日 NOAA 文件重建 SST。保留原线性插值。
- `REBUILD_FIELDS=1 bash sh/submit.sh all` 读取 rt52、cj50 和 gb6，重新生成 ERA5 和 MLD 日值。需要 NetCDF C 库、g++ 和对应存储权限。
- `RECLUSTER=1 bash sh/submit.sh all` 重做 10 个变量 × 25 个时点、PCA 和 k-means。默认直接使用论文分型。重做时允许类别编号置换，若分组成员变化则停止，避免错用论文类型。

## 代码顺序

1. **Detect**　`detects.m` 是存档原函数。论文更新使用 `detect_tile.m → detect_fixed.m → assemble.m`，读取已有 mclim 和 m90，保留其余时段的 mhw_ts。用 SST ≥ m90 识别连续至少 5 天的段，再合并间隔不超过 2 天的合格段。写回 2019-12-01 至 2021-02-01、2022-12-01 至 2023-12-31，计算时包含额外的前后日期。mhw_ts 存事件期 SST 异常，非事件为 NaN。此流程不重估历史阈值。
2. **Smooth grid cell MHW**　`prepare_domain.m → grid_nearby_index.m → smooth_year.m → smooth_grid.m`。经纬方向各取 ±2.5°，经度首尾相接。固定海域有 29,067 个格点。仅当天 SST 和气候态有效的海洋格点参与投票，比例 ≥ 0.5 且中心有效才保留。稀疏矩阵 W 批量计算，`convzz.m` 保留原逐格写法。
3. **Track**　`track_mhw.m → mhwtrack.m`。逐年平滑后将 42 年连续追踪。经度周期八连通，初始斑块 ≥ 25 格，重叠阈值 0.5，轨迹 ≥ 5 天。
4. **SPN**　`footprints.m → radius.py → project_month.m → spn.m → reduce_spatial.m`。每天先处理跨经线坐标再求中心。R 为全生命周期内相对各自当日中心的最大投影距离。取样半径 2R + 223 km，输出半径 2R，50 × 50 极坐标网格。插值使用 linear，外推使用 none。保留每个场本身的 NaN，陆地上的大气场不另加海洋掩膜。
5. **Composite**　事件第 1 天到最后一天对应 0 到 1，在 0、0.25、0.5、0.75、1 处按事件日线性插值。插值权重不足的格点保留 NaN。先按轨迹插值，再对有效事件等权合成。SPN 的 MLD 限于 1993–2023 年 BRAN2020。聚类的 MLD 在 1982–1992 年还使用 ACCESS-OM2。

## 结果

- `outputs/MHW_noaa_1982_2023_calendar2020.mat` 保存 mhw_ts、mclim、m90。年度平滑结果在 `annual/smooth_YYYY.mat`，包括 mask 和 valid。
- `outputs/tracks_oisst_1982_2023_calendar2020.mat` 保存 tracks、time、lon、lat 和 audit。轨迹的 day 是从 1982-01-01 起算的 MATLAB 索引。
- `metrics/types.mat` 保存原始编号 k 和论文编号 type。论文 Type 1–5 对应原聚类 2、4、5、3、1，分别为 1,973、1,487、1,600、2,008、1,497 条。
- `composites/stages_YYYYMM.mat` 保存插值所需事件日的空间场。每份 `composites/mean_XX.mat` 中，`all_events` 为全部事件，`n_all` 为有效事件数，`best` 和 `five` 为原聚类顺序，`by_type` 为论文顺序，维度为半径 × 方位角 × 生命周期 × 类型。

| XX | 物理量 | XX | 物理量 |
|---|---|---|---|
| 01 | SSTA | 07 | SSTA 时间变化率 |
| 02 | 净表面热通量异常 | 08 | 绝对地面气压（hPa） |
| 03 | 潜热通量异常 | 09 | 2 m 气温异常 |
| 04 | 感热通量异常 | 10 | 总云量异常（百分点） |
| 05 | 净短波异常 | 11 | 混合层深度异常 |
| 06 | 净长波异常 | 12 | 10 m 日平均风矢量的模长异常 |

例如，读取论文 Type 3 在生命周期中点的 SSTA。

```matlab
load('composites/mean_01.mat','by_type')
sst_here=by_type(:,:,3,3);
```
