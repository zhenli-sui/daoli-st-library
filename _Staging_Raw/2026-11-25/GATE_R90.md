# GATE_R90 — 编译验证席裁决表（2026-11-25）

**裁决：PASS** ｜ PASS 40 / FAIL 0 / EXEMPT 0 ｜ 通过率 100.0%

| 闸 | 口径 | 结果 |
|---|---|---|
| L2 真编译 | RuSTy 1.0.8 `plc.exe --check`，jobs=1 串行 | 40/40 PASS，用时 14.9s（0.37s/件） |
| 负向对照 | 与主闸同一 check_one 路径 | 8/8 命中（证明能 FAIL） |
| R17 跨文件 ENUM | 全库 1913 个 .st，1224 个类型名 | 6 个新 ENUM 零冲突 |
| L3 向量门 | `_TESTS/<Name>.json` | **未执行（不参与本轮裁决）** |

## 逐件裁决表

| 序号 | 文件名 | 裁决 | 错误码 | 原因 | 建议动作 |
|---|---|---|---|---|---|
| 1 | FC_DL_RoRecoveryCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；88行/3输出全赋值；红线全清 | 入库 |
| 2 | FC_DL_RoFluxCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；93行/3输出全赋值；红线全清 | 入库 |
| 3 | FC_DL_RoOsmoticPressureCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；85行/2输出全赋值；红线全清 | 入库 |
| 4 | FC_DL_RoNetDrivingPressureCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；91行/2输出全赋值；红线全清 | 入库 |
| 5 | FC_DL_RoConcentrationPolarizationCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；89行/2输出全赋值；红线全清 | 入库 |
| 6 | FC_DL_RoScaleSaturationIndexCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；134行/3输出全赋值；红线全清 | 入库 |
| 7 | FC_DL_RoBrineFlowTargetCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；85行/2输出全赋值；红线全清 | 入库 |
| 8 | FC_DL_RoStagePressureDropCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；93行/3输出全赋值；红线全清 | 入库 |
| 9 | FB_DL_RoPermeateQualityWatch.st | **PASS** | - | L2 rc=0（RuSTy --check）；182行/6输出全赋值；红线全清 | 入库 |
| 10 | FB_DL_RoMembraneFlushSeq.st | **PASS** | - | L2 rc=0（RuSTy --check）；254行/7输出全赋值；红线全清 | 入库 |
| 11 | FC_DL_AirCompSpecificPowerCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；97行/4输出全赋值；红线全清 | 入库 |
| 12 | FC_DL_AirCompFreeAirDeliveryCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；112行/3输出全赋值；红线全清 | 入库 |
| 13 | FC_DL_AirDewPointCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；119行/3输出全赋值；红线全清 | 入库 |
| 14 | FC_DL_AirLeakRateCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；109行/3输出全赋值；红线全清 | 入库 |
| 15 | FC_DL_AirReceiverSizingCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；92行/2输出全赋值；红线全清 | 入库 |
| 16 | FC_DL_AirPipePressureDropCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；114行/4输出全赋值；红线全清 | 入库 |
| 17 | FC_DL_AirNozzleConsumptionCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；122行/4输出全赋值；红线全清 | 入库 |
| 18 | FC_DL_AirCompLoadUnloadHystCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；123行/6输出全赋值；红线全清 | 入库 |
| 19 | FC_DL_AirDryerPurgeLossCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；119行/4输出全赋值；红线全清 | 入库 |
| 20 | FB_DL_AirCompressorMasterSeq.st | **PASS** | - | L2 rc=0（RuSTy --check）；288行/10输出全赋值；R21 观察：fCycleS 为 VAR_INPUT，已过 ABS>DL_EPS 零闸 | 入库，R21 挂账观察 |
| 21 | FC_DL_CoaterWetThicknessCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；93行/2输出全赋值；红线全清 | 入库 |
| 22 | FC_DL_CoaterArealLoadingCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；107行/4输出全赋值；红线全清 | 入库 |
| 23 | FC_DL_CalenderGapCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；96行/3输出全赋值；红线全清 | 入库 |
| 24 | FC_DL_CalenderLineLoadCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；87行/3输出全赋值；红线全清 | 入库 |
| 25 | FC_DL_ElectrodePorosityCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；87行/2输出全赋值；红线全清 | 入库 |
| 26 | FC_DL_ElectrodeCompactionRatioCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；93行/3输出全赋值；红线全清 | 入库 |
| 27 | FC_DL_CoaterDryZoneHeatCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；114行/4输出全赋值；红线全清 | 入库 |
| 28 | FC_DL_CoaterSolventBalanceCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；112行/4输出全赋值；红线全清 | 入库 |
| 29 | FC_DL_CoaterTensionZoneCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；103行/3输出全赋值；红线全清 | 入库 |
| 30 | FB_DL_CoaterGapTrimSeq.st | **PASS** | - | L2 rc=0（RuSTy --check）；278行/7输出全赋值；红线全清 | 入库 |
| 31 | FC_DL_FloatBathTempProfileCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；139行/4输出全赋值；红线全清 | 入库 |
| 32 | FC_DL_GlassRibbonWidthCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；105行/3输出全赋值；红线全清 | 入库 |
| 33 | FC_DL_GlassThicknessCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；99行/3输出全赋值；红线全清 | 入库 |
| 34 | FC_DL_LehrAnnealingScheduleCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；110行/4输出全赋值；红线全清 | 入库 |
| 35 | FC_DL_GlassResidualStressCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；112行/4输出全赋值；红线全清 | 入库 |
| 36 | FC_DL_TinBathAtmosphereCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；110行/3输出全赋值；红线全清 | 入库 |
| 37 | FC_DL_FloatBathDrossCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；113行/3输出全赋值；红线全清 | 入库 |
| 38 | FC_DL_GlassCutOptimizeCalc.st | **PASS** | - | L2 rc=0（RuSTy --check）；143行/5输出全赋值；R18 仅注释提及 DOWNTO，代码 0 处 | 入库 |
| 39 | FB_DL_LehrZoneTempSeq.st | **PASS** | - | L2 rc=0（RuSTy --check）；212行/5输出全赋值；R21 观察：fCycleS 为 VAR_INPUT，已过 ABS>DL_EPS 零闸 | 入库，R21 挂账观察 |
| 40 | FB_DL_FloatBathTopRollSeq.st | **PASS** | - | L2 rc=0（RuSTy --check）；306行/9输出全赋值；R21 观察：fCycleS 为 VAR_INPUT，已过 ABS>DL_EPS 零闸 | 入库，R21 挂账观察 |

## 负向对照（证明闸能 FAIL）

| 组 | 夹具 | 期望 | 实测错误码 | 命中 |
|---|---|---|---|---|
| 1 | 缺 END_METHOD | E006 | E006,E007 | 是 |
| 2 | METHOD 位置错（置于代码体后） | any | E007,E007,E007,E007,E007,E007,E007,E006,E007 | 是 |
| 3 | 未知类型 E_DL_NoSuchType | E052 | E052 | 是 |
| 4 | 使用未声明标识符 | E048 | E048 | 是 |
| 5 | 缺 END_IF（开闭不配平） | any | E006,E007 | 是 |
| 6 | 缺桩声明（去掉 iec_std_stub.st） | 报错 | E048,E052,E094 | 是 |
| 7 | 真实件变异 M1_drop_END_IF | 报错 | E006,E007 | 是 |
| 8 | 真实件变异 M2b（注入未声明 fGhostVar） | 报错 | E048 | 是 |

## R17 跨文件符号表

| ENUM | 定义次数 | 定义文件 | 冲突 |
|---|---|---|---|
| E_DL_RoFlushState | 1 | DL_Process\FB_DL_RoMembraneFlushSeq.st | 无 |
| E_DL_AcmState | 1 | DL_Process\FB_DL_AirCompressorMasterSeq.st | 无 |
| E_DL_CgtState | 1 | DL_Process\FB_DL_CoaterGapTrimSeq.st | 无 |
| E_DL_FbtState | 1 | DL_Process\FB_DL_FloatBathTopRollSeq.st | 无 |
| E_DL_RpqwState | 1 | DL_Process\FB_DL_RoPermeateQualityWatch.st | 无 |
| E_DL_LztState | 1 | DL_Process\FB_DL_LehrZoneTempSeq.st | 无 |

40 件内部互相重名：无；新件与存量跨文件重名：无
