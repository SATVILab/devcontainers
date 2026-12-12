# CytoTrol control and reference counts

The validation uses Greg Finak's public [flowWorkspaceData](https://github.com/RGLab/flowWorkspaceData/tree/cb0c7218b7259df031ba570621f2f3dca030a494/inst/extdata)
test data ([GPL-2](https://github.com/RGLab/flowWorkspaceData/blob/cb0c7218b7259df031ba570621f2f3dca030a494/DESCRIPTION)).
The runner fetches only `manual.xml` and `CytoTrol_CytoTrol_1.fcs`, checks
their SHA-256 digests and mounts them read-only. Neither file is baked into
the image. The control file is independent of the projects that supply the
dependency versions.

[CytoML's upstream test](https://github.com/RGLab/CytoML/blob/36d4df34f0ea6bcd04ba2fb32afaddb17bb14330/tests/testthat/test-flowjo2gs.R)
uses workspace group 4 (T-cell). The filename occurs in five groups.
Group 4 selects SampleNode 19 with 119,531 events in 12 channels. FlowJo
9.5.2 recorded counts in each nested Population element. The 24 paths and
counts in `validate.R` agree exactly with the independent
[flowWorkspace reference table](https://github.com/RGLab/flowWorkspace/blob/8effc3f328c1304255bbf701d188d6304cfd9192/tests/testthat/expect_result/getPopStats_gh.csv)
column `flowJo.count`. Its `flowCore.count` column supplies a second
historical R baseline. That table dates back to [2016](https://github.com/RGLab/flowWorkspace/commit/2b35bdc2541c24412389a16b5cdae39d5ee3acaa)
and does not identify a matching R and package build for either test image.

## Reading the results

* Each row reports the recomputed membership count and signed differences
  from both reference counts. Every child must be a subset of its parent.
* The two scatter polygons must use the recorded axes and vertices. An
  absolute coordinate tolerance of 0.02 covers single-precision rounding
  near 260,000. The negated debris rectangle and the five-vertex singlets
  polygon are evaluated separately on raw FCS events. Every membership bit
  must agree. The expected counts are 91,720 and 87,022. The latter is
  11 below the FlowJo count and agrees with the historical R result.
* For all gates, compare the fraction of parent events with FlowJo's
  fraction. The absolute difference must be at most 0.003 (0.3 percentage
  points) **per gate**. CytoML uses 3e-3 in its frequency test. Here the
  limit is applied individually. The largest discrepancy in the archived
  R table is 0.002781847 for CD3+. This cross-software check allows small
  differences between gating implementations. It does not establish that
  arbitrary workspaces reproduce exactly.
* Set `CYTOMETRY_REPORT` to write a CSV from the first run. In another
  offline process with the same image, set `CYTOMETRY_REFERENCE` to that
  CSV. The runtime identifier, paths and every count must agree exactly.
  This additional check measures repeatability within one environment.
