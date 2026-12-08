# 战报 · MIXED-R160（2026-12-08 12:0x–13:0x）

独立语义净增 **+13**（导入 +1 / 自研 +12）
T2+ 占比 **100%**（本班新增件；导入件记 T1 不计入 T2）
桶增量 B1+0 B2+0 B3+0 B4+0 B5+0 B6+1 B7+12 B8+0
死链 D 0 ｜ 重复 R 0（本班）｜ 三方对账 OK

## 一、开工体检：修掉一个"假死链"口径事故
- 基线审计报「registry 5,467 / 可读 4,440 / 死链 1,027 / 独立语义 3,841」，与 R159 记录的 4,868 差 1,027。
- 根因：1,027 条 `file_path` 写成**相对路径**（如 `DL_MathData/xxx.st`），审计器 cwd=`_tools` 时解析不到；从 `C:\Library` 跑又能解析 → 数字随 cwd 抖动（同一进程连跑 6 次，0 与 1,027 交替出现）。
- 处置：备份 `INDEX_REGISTRY.json.bak_r160_pre`，归一化 1,027 条为绝对路径（全部 1,027 条确认文件存在）。修复后 5,467/5,467、死链 0、独立语义 4,868，与 R159 对齐。**此项为数据完整性修复，不计产能。**

## 二、A 段导入线：accepted=1/426（卡点，必须记录）
- `_import_run.py --apply` 20 仓：cand 426 → self 0 / closure 0 → **accepted 1**（BASG-Support/TwinCAT_3_Lib，落 B6）。
- 首次全 0 的直接原因是**工具回归**：`oss_batch.py` DUT 内联器判定"是否已自带 TYPE 头"用了 `^\s*TYPE`，而 DUT 声明以 `///` 文档注释开头 → 失配 → 二次包裹 → 头部 `E007 expected DataTypeDefinition`，全批报废。已修（先剥前置注释行再判），单仓复测头部正常。
- 修后仍有 425 件被拦，错误分布：**E052 25（`I_*` 接口未定义）/ E138 12（`INTERNAL` 保留字）/ E007 10（TwinCAT OOP 表达式）/ E048 10（跨库引用）**。
- 关键结论（已实测）：`plc.exe` **不支持 INTERFACE 语法**（构造最小用例得 E007 END_INTERFACE），故 E052 类接口件**结构上不可移植**，不是配置问题。
- 池子判断：`_oss_cache` 86 仓以 TwinCAT OOP / 接口化库为主，通过率 0.23%。**600/日 不能靠这条线**，需换原料源（按"最小 ST 文件数+非 OOP"过滤），否则每班只能拿到个位数。

## 三、B 段自研：B7 20 件铸造，撤稿 8，入账 12
- 造纸 10：配浆浓度混合 / 填料配比 / 伏辊真空需求 / 复卷切边损 / 纸机提速斜坡联锁（保留 5）
- 锂电 10：浆料固含量 / 涂布面密度 / 化成工步电流 / 除气真空判定 / 卷绕张力锥度 / 极耳电阻焊能量 / 老化容量保持率（保留 7）
- **撤稿 8 件（语义与既有件重叠，未改名蒙混）**：
  - `PaperDryerSteamDemandCalc` ← 撞 `PaperDryerSteamDemand`
  - `PaperHeadboxJetRatioCalc` ← 撞 `PaperHeadboxJetRatio`
  - `PaperPressNipLoadCalc` ← 撞 `PaperPressNipLinearLoad`
  - `PaperStockRefinerEnergyCalc` ← 撞 `PaperRefinerSpecificEnergy`
  - `PaperBasisWeightDeviationCalc` ← 撞 `PaperBasisWeightCalc`
  - `LithiumElectrolyteFillWeightCalc` ← 撞 `LithiumElectrolyteFillCalc`
  - `LithiumOvenZoneTempRampCalc` ← 撞 `LithiumDryerZoneTempRamp`
  - `LithiumCalenderGapSetCalc` ← 撞 `LithiumCalendarGapToDensity`
- **新判例**：造纸/锂电两域已被历轮填到 42+41 件，**语义空间接近饱和**，与"水处理线"同一性质。下轮 B7 须换域（玻璃深加工 / 制药 GMP / 纺织印染 / 铸造）。

## 四、质量闸（逐件，无整批结论）
- 12/12 PASS（rc==0、无 `error[`、>400 B；stdout/stderr 分读并剥 ANSI）。
- 换序复测 8/8 一致（stub 与源对调仍 rc=0）。
- 负向对照 3/3 出码：E048 / E006+E007 / E031。
- 测试状态：**待执行**（T3=0，不把测试计划写成通过）。

## 五、收尾
- registry 5,467→5,480，可读文件 5,480，死链 0；独立语义 4,868→4,881。
- AUTHOR_LOG 已追加；群 `oc_b6dc…5526` 已发（bot）。
- 欠账：12 件 T3 运行测试；1 件导入件 T1 待补 T2；A 段原料源待换。
- 磁盘 2.5 GB（写即扣、删不还）。
