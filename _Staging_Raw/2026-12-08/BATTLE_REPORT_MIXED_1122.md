# 战报 · MIXED-R158（2026-12-08 11:2x）

独立语义净增 +22（导入 +0 / 自研 +22）
T2+ 占比 100%（本班新增件 22/22 全 T2；导入件记 T1 不计入 T2，本班导入 0 件入库）
桶增量 B1+0 B2+0 B3+0 B4+12 B5+0 B6+0 B7+10 B8+0
死链 D 0 ｜ 重复 R 378 组 / 虚增 599 ｜ 三方对账 OK（registry 5,431 ≡ 可读 5,431）

## 一、数字
- 独立语义 4,810 → **4,832**（10 天到 1 万的进度 48%，本班 +22 = 目标的 3.7%）
- registry 5,409 → 5,431；T2 2,797 → 2,819；T3 仍 2（未补运行测试，不伪造）
- 磁盘 2.56 GB 可用（护栏判定"可用但紧张"，按令不开清理）

## 二、A 段导入线（开了，但近乎空转）
- `_import_run.py --apply` 扫 19 仓：cand=433，self=0，closure=7，**accepted=7**（SRCI 1 / tco 1 / TcOpen 1 / aixocat 4）。
- **卡点（不许静默）**：① `_oss_cache` 86 仓已收割见底，剩余候选 91 件全撞 dup、132 件 TwinCAT OOP 不可移植；② accepted=7 但**未见写入 INDEX_REGISTRY**——引擎只落 `_import_work`，登记环节未触发，故本轮导入净增记 0（下轮须查 oss_batch 登记分支）；③ 队列 `--next 6` 取出的 6 仓全是 docs/配置文件（2~26 KB，无 ST 源），不足以补池。
- 结论：导入线当前 **不能作为 600/日 的主力**，须先修登记环节 + 换仓库发现策略。

## 三、B 段自研（两包 22 件，全 PASS）
- **B7 矿山 +10**：带式输送机跑偏分级停机、顶板来压预警、爆破炮烟稀释时间、煤自燃标志气体指数、瓦斯抽采浓度联锁、局部通风机双机切换、多绳提升张力差、避难硐室正压供氧、分支风量分配偏差、降尘用水量。
- **B4 协议帧层 +12**：M-Bus 4（可变帧解析 / DIF-VIF 编码 / 多帧重组 / 地址冲突巡检）、KNX 4（短帧偶校验编解码 / DPT 时间帧 / 组地址过滤 / 总线优先级退避）、POWERLINK 4（SoC 帧构建 / 节点识别扫描 / 周期抖动监视 / PRq-PRes 帧序校验）。
- **撤稿 4 件（撞车，非改名蒙混）**：MineMainFanDutyPointChk ≡ 既有 MainFanOperatingPoint；MineSumpPumpDutyCycleSeq ≡ SumpPumpScheduleCalc；MineWaterInrushVolumeCalc ≡ WaterInflowBalanceCalc；MineVentilationResistanceCalc ≡ AirwayResistanceCalc。撤下后补写 4 个新题（跑偏/顶板/炮烟/自燃）。
- 开工预检：32 个候选名做 os.listdir 全扫 + 去前缀名双查，精确撞名 0；但仍漏掉同前缀语义级重叠 4 处 → **教训升级：撞名检查必须读同族既有件的实际语义，不只比名字**。

## 四、质量闸
- 逐件 `plc --check`（stdout/stderr 分读、剥 ANSI、error+┌─ 配对）：**22/22 PASS**，均 >2.7 KB。
- 首次闸门 2 件 FAIL：`FC_DL_KnxShortFrameCodec`、`FC_DL_PowerlinkSocFrameBuild` 均 **E062（DINT 不是 ANY_BIT）**——SHR/SHL 位运算坑复现；改"除法+取模"后复闸 PASS。
- 换序复测 8/8 一致 PASS（源在前、stub 在后）。
- 负向对照 3/3 捕获（未定义类型→E052、类型不符→E031、缺 END_IF→E006+E007）。
- 测试状态：全部"待执行"，无一写成"通过"。

## 五、欠账与下轮
1. **导入登记链断**：accepted 与 registry 脱钩，先修再谈 600/日（最高优先）。
2. 仓库发现：现有 queue 剩 89 仓质量差，需换关键词/最小 ST 文件数过滤重采。
3. 22 件 T3 运行测试待 MAINTAIN 班；T1 欠账本班无新增。
4. B7 剩余空间：矿山通风水害已打穿大半，下轮转"电解铝/阳极效应"或"汽轮机辅机"（两者均 0 覆盖）。
