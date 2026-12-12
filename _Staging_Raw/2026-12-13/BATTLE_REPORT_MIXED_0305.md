# R185 MIXED 班次战报（2026-12-13 03:05，磁盘节流 20 件）
独立语义净增 +20（A 开源 0 / B C2ST 0 / C 虚拟场景 14 / D AUTHOR 6 / 存量 0）
T2+ 占比 56.9%（T2 4,600 + T3 2 / registry 8,081）
桶增量 B1+0 B2+2 B3+5 B4+0 B5+0 B6+0 B7+13 B8+0
死链 0 ｜ 重复 397 组（虚增 624，本轮新增 0）｜ 三方对账 异常（registry 8,081 / 唯一路径 8,072 / 磁盘 DL_*.st 9,109）
班次 1 班 ｜ 累计 20 件 ｜ 单班均耗 约 8 min

## 一、口径（开工实测，非估算）
- `unit_audit.py`（cwd=C:\Library）：registry 8,061 ≡ 可读 8,061，死链 0，独立语义 **7,437**，缺口 2,563。
- `three_path_stat.py` 基线：A 2,307 ｜ B 123 ｜ C 811 ｜ D 4,806（独立语义合计 8,047，含 9 条历史重名）。
- 收工实测：registry **8,081**，独立语义 **7,457**（+20），死链 0，T2 4,580→**4,600**。

## 二、终止条件与产能取舍（如实记录）
- `round_guard --pre --write-lock MIXED --target 100` 返回 **exit 2**：`[LOCK] 无锁`（无 `.round.lock`，非僵尸锁）→ 真因是 **C: 可用 0.70 GB < 1.0 GB 拒跑线**，97~99% 占用。
- 按【抗停摆条款 3】磁盘节流：本轮上限压到 **20 件**，登记/战报/飞书/解锁四步完整执行；同时触发循环终止条件 ②（可用 <1.2 GB），故**不连跑第 2 班**。
- 磁盘三次实证仍成立：写入即扣减、删除不回收（本轮写 20 件后 0.74→0.70 GB，扣减来自 registry 重写）。清理不构成产能手段，唯一解是宿主扩容或人工清 AppData 内 1.16 GB 更新包（属 No-Go 区，不代删）。

## 三、C 虚拟场景 14 件（origin=scenario-synth，14 个行业域）
| 域 | 组件 | 实算验收值 |
|---|---|---|
| 矿山选矿 | FC_DL_BallMillBallChargeCalc | 218.12 t（φ3.6×11、充填 34%） |
| 粮仓输送 | FC_DL_BeltConveyorTensionCalc | 紧边 12,005.37 N / 松边 3,405.37 N（欧拉式，μ0.35、包角 3.6 rad） |
| 电梯 | FC_DL_ElevatorUpsChargeTimeCalc | 11.52 min（5 F/96 V、2.2 kW、η0.88） |
| 制药灭菌 | FC_DL_SterilizeF0ValueCalc | F0=19.29 min（121.4 ℃/18 min、Z=10） |
| 仪表 | FC_DL_TCoupleColdJunctionCalc | 486.13 ℃（18.6 mV、冷端 28 ℃、40.6 uV/℃） |
| 配电 | FC_DL_VfdCabinetThermalMarginCalc | **−35.0%**（45 kW、η0.96、6.5 m2、ΔT15 K → 散热不足） |
| 矿山筛分 | FC_DL_ScreenClassEffCalc | 90.13% |
| 食品蒸发 | FC_DL_SugarEvapSteamDemandCalc | 4,048.73 kg/h（2400 kW、2200 kJ/kg、0.97） |
| 食品浓缩 | FC_DL_JuiceEvaporatorLoadCalc | 9,517.24 kg/h（88%→42%、12 t/h） |
| 泵站 | FC_DL_OrificeDischargeCalc | 270.66 m3/h（DN150、Cd0.62、2.4 m） |
| 换热站 | FC_DL_PipeVelocityCheckCalc | 1.59 m/s（DN200、180 m3/h，未超 2.0） |
| 电力 | FC_DL_SteamPipeThermalGrowthCalc | 101.76 mm（32 m、12e-6/K、20→285 ℃） |
| 半导体 | FC_DL_VacChamberBackfillTimeCalc | 3.08 min（1.8 m3、1→600 mbar、0.35 m3/min） |
| 船舶 | FC_DL_BallastPumpShaftPowerCalc | 66.80 kW（320 m3/h、28 m、η0.76） |

## 四、D AUTHOR 6 件（origin=original-author）
- FC_DL_LoadCellCreepDriftCalc 0.9322 %FS（称重蠕变，2.0 mV/V、80%、1.5%/30min、45 min）
- FC_DL_ValveDeadbandHystCalc 有效偏差 1.6（死区 0.8 / 回差 0.5 / 上周期 0.4）
- FC_DL_ActuatorFollowDevCalc 3.8%（指令 65、反馈 61.2、容差 3 → bOk=FALSE）
- FC_DL_EmaFilterAlphaCalc α=0.8752（Δt 0.2 s、τ 1.5 s）
- FC_DL_ServoAccelTimeCalc 0.3675 s（J 0.0062 kg·m2、3000 r/min、Ta 6.5、Tl 1.2）
- FC_DL_BumplessSwitchBiasCalc 积分预置 104.8（手操 62%、SP 80、PV 76、Kp 2.4、Ki 0.5）——**本轮新增族 x01，ST 体与 py 闭式同构**

## 五、闸门（逐件，无整批结论）
- 编译闸：**20/20 PASS**（rc=0、无 `error[`、均 >400 B；stdout+stderr 同读后剥 ANSI 配对；单进程 jobs=1）。
- 换序复测：**8/8** 一致（stub 与源参数顺序对调）。
- 负向对照：**3/3 真实出码** — E048（未定义函数）/ E006+E007（VAR 段缺分号）/ E037+E062（STRING→REAL）。
- 撞名闸：三层比对 + 登记前二次全表查重，**命中 6 件全部整题换新**（未改名蒙混）：
  DieCastClampForce（撞 DieCastLockingForce）｜CoolTowerApproach（撞 CoolingTowerApproach）｜
  SteamValveCvSizing（L1 全等）｜SawArcHeatInput（撞 LaserWeldHeatInput）｜PidAntiWindupBack（撞 FC_PidAntiWindupBackCalc）｜
  AlarmPriorityClass（撞 AlarmRootCauseClosure）｜BatchPhaseRemain（L1 全等）。
- 数值回代：**20/20 由 `_r180_lib.emit` 的 py 侧脚本算出并写入头注释**，无手写数字。
- 依赖闭包：本轮 20 件全为自足件（零跨件调用），单文件即可编译，无需带依赖联编。

## 六、欠账与卡点
- 20 件 T3 运行测试待补（并入 QUALITY_DEBT，30 天内）；本轮**未伪造 T3**。
- 磁盘：C: 可用 0.70 GB（99%），`--pre` 下轮仍会返 exit 2；不扩容则每班只能 20 件。
- 历史遗留：未登记件 997（磁盘 9,109 vs registry 8,081）、历史重名 9 条（唯一路径 8,072）。
- A 路径：87 仓已证全冗余，需 S0 供行业专用新仓源；B C2ST 22 条 ready 全落已覆盖域，本轮按令 0 件。
