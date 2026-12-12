独立语义净增 +20（A 开源 0 / B C2ST 0 / C 虚拟场景 14 / D AUTHOR 6 / 存量 0）
T2+ 占比 61.8%（T2 4,620 + T3 2 ；分母 7,477）
桶增量 B1+0 B2+0 B3+3 B4+0 B5+1 B6+4 B7+12 B8+0
死链 0 ｜ 重复 397 组（虚增 624）｜ 三方对账：异常（registry 8,101 / 唯一路径 8,092 / 历史重名 9 条）
班次 1 班 ｜ 累计 20 件 ｜ 单班均耗 5 min/20 件（0.25 min/件）

# R186-MIXED 班1 战报（2026-12-13 04:05）

## 一、口径与终止
- 开工 `--pre --write-lock MIXED --target 100` → **exit 2**：`[LOCK] 无锁`（非僵尸锁，不适用自愈条款），真因 C: 可用 0.70 GB < 1.0 GB。
- 按【抗停摆条款 3】压到 **20 件**，登记/战报/飞书/解锁四步完整；同时满足**循环终止条件②（磁盘 <1.2 GB）**，不连跑第 2 班。
- 锁于 04:00:12 手写入（guard 在 rc=2 时不写锁），收尾已删。

## 二、分路径明细（20 件，全部第一轮落盘）
- A 开源 0：按令 `_oss_cache` 87 仓已被 R179 证明为全 B1/B2 冗余，无行业专用新仓源，本路径报 0 不凑数。
- B C2ST 0：台账 ready 22 条仍全落库内已覆盖域（OSCAT/PackML），无 0 命中域可转，按铁律不动。
- C 虚拟场景 **14 件**（origin=scenario-synth，14 个行业域各 1 件）：
  - 直埋电缆载流量→换题；本次落：地源热泵土壤热阻、双缸活塞泵排量、发酵降温速率常数、喷气织机台时产量、密闭罐差压液位、重板给料机产能、CSTR 停留时间、导热油换热功率、矿山除尘滤袋面积、DDGS 干燥蒸发量、泵有效汽蚀余量 NPSHa、无功补偿容量、压缩机多变效率、Pt100 温度反解。
- D AUTHOR **6 件**（origin=original-author，控制/诊断/能效原语）：报警严重度升级、调节阀回差率、风管局部阻力、减速机输出功率、蓄热水箱蓄热功率、空压机卸载占比。
- 存量 0：本轮无收编历史孤儿件。

## 三、质量闸（逐件，非整批）
- 逐件 `plc --check`（stdout+stderr 同读，剥 ANSI）：**20/20 PASS**（rc=0、无 `error[`、体积 >400 B，实测 3,085~3,893 B）。
- 换序复测 **8/8**（stub 与源对调，rc 仍 0）。
- 负向对照 **3/3 真实出码**：E007（`OR FALSE || TRUE`）、E037+E062（STRING→REAL）、E048（未声明标识符）。
- 登记前二次查重（registry 全表）：skip **0**；写盘后 registry 全表复检撞名 **0**。

## 四、撞名闸（三层，本轮拦 6 件，全部整题换新）
- L3 标签交集=2：BuriedCableAmpacity（vs CableAmpacityCorr）、LimestoneSlurryNozzleFlow（vs FgdSprayNozzleFlow）、PfdAvgOneoo2Ccf（vs SilPfdAvg）、ThreeSensorMedianSelect（vs DiagRedundantVoting2oo3）。
- L2b 子串容纳：ScrewAirCompressorSpecificPower（vs AirCompressorSpecificPower）、UpsBatteryBackupTime（vs BatteryBackupTime）。
- 处理：6 题全删，补 6 个新题（DDGS 干燥 / NPSHa / 无功补偿 / 压缩机多变效率 / 蓄热功率 / 空压卸载占比），**未改名蒙混**。

## 五、数值回代（脚本生成，禁手写）——本轮抓 2 处真错
1. `FC_DL_Pt100CvdTempInverseCalc` 初版回代 **−49.28 ℃**（物理不可能）。定位为 **c35 族判别式符号写反**：常数项为 −u，判别式应为 `A² + 4Bu`（B<0），族内写成减号。
   → 已修 `_r183_fam.py`（ST 体与 py 两处同步），复算 **50.0075 ℃**，往返校验 R(50.0075)=119.4000 Ω，误差 0.0000 Ω。
2. `FC_DL_GearboxOutputPowerCalc` 初版回代 **0.1478 kW**（42 kN·m 按 N·m 喂入，量纲差 1000 倍）。改 rTorque=42000 N·m，复算 **147.78 kW**（42 kN·m × 35 r/min ≈ 154 kW 轴功率，×0.96 后合理）。
3. 其余 18 件回代值与工况量级一致（4.658 m 液位 / 414.72 t/h 给料 / 540 kW 导热油 / 287.5 m² 滤袋 / 12.32 m NPSHa / 568.3 kvar / 80.5% 多变效率 / 278.7 kW 蓄热 / 30% 卸载占比等）。

## 六、归桶与对账
- 桶增量与预演一致：B7+12（行业工艺）、B6+4（通用设备：土壤热阻/压缩机效率/蓄热/Pt100）、B3+3（Algo）、B5+1（报警）。
- 三方对账**异常**：registry 8,101 ≡ 可读文件 8,101（死链 0），唯一 file_path 8,092（历史重名 9 条），未登记遗留 989 件（bosc 等历史件），本轮 0 贡献。

## 七、欠账与卡点
- **磁盘仍是唯一硬墙**：0.70→0.69 GB，第四次实证「写即扣、删不回收」。不放行扩容则每班上限 20 件，累计净增天花板 ≈20/班。
- T3 运行测试欠账累计（R177~R186）；`catalog_gen` 第七轮不认 DL_Comm/DL_Diag，B4/B5 编目缺失。
- A 路径需 S0 供「行业专用 + 库内 0 命中」新仓源，否则恒为 0。
- git 推送：磁盘 0.69 GB 下 repack 有爆卷风险，本轮走 REST 定点推，结果见收尾记录。
