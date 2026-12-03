# QG-3 质量审校汇总 · SH-R106

**审校对象**：R105 孤儿在制 44 件 ｜ **审校方式**：WS-05 双席并行独立审校（A 席 24 件 / B 席 20 件，均只读），主控汇总
**前置状态**：44 件全部 QG-1 PASS → QG-2 首裁 **0/44**（E048 未声明标识符）→ WS-06 机械补声明 177 条 + 补 DUT 9 个 + 数组清零改 FOR → QG-2 终裁 **44/44 PASS** → QG-1 复检 **44/44 PASS**

## 一、最终判定

**QG-3 PASS 0 ｜ MAJOR 44 ｜ 判重拒收 2 ｜ 入库 0 ｜ 隔离 44**

判定依据不是「编译未过」（编译已全绿），而是两族**设计层系统性缺陷**，属 ME 不属 MAJOR 修补：

### SY-1 相完成定时器被复用为超时故障判据（9 件）
段 3（故障源）先于段 4（相位机）执行，两者共用同一 `ton.Q` → **正常完成那一拍必然被判超时故障**。
命中：OrganicRegen 6 段全中（L196-201 vs L236/242/250/256/265/273）、Rectifier 码14、SynthesisLoop 码10/12/21、Strip 码104、Wash 码104、Saponif 码107、MixerSettler 码104/105、CatReduction 码106、SynGas 码107。
修法：超时判据必须写「超时 AND NOT 本相完成判据」，或 PT 取 `tNormal + tMargin`。

### SY-2 故障判据缺相门控 → 冷态恒真、上电即锁存（9 件）
上电时泵未启/槽空/蒸汽为 0，判据立即成立 → 状态机永不可启动。
命中：CatReduction 码105、Rectifier 码9/10/18、SynGas 码102、SynthesisLoop 码5/9/16/20/25、MixerSettler 码103、OrganicRegen 码2/4/14/16、Strip 码102/103/106、SxTrain 码15/19/20、Wash 码102。
修法：工艺量越限判据统一加 `_eState` 许可集合门控。

### 其他高频缺陷类
| 缺陷类 | 件数 | 代表 |
|---|---|---|
| 除子闸滞后（`/x` 在判零之前） | 9（全为 FC） | RareEarthDistribution L82、MethanolEquilConv L98、PelletMillPowerLoad L89-90 |
| EXIT_DUAL 故障分支二次改写 | 8 | SpectroCalibUpdate L327、KnifeTrim L241、Wash L175 |
| R23 算例不可复算 | 2 FC + 1 无效算例 | SpectroBaseline（分母 `i3-i1+1` vs 头注 249）、SpectroPlsPredict（`_fSum*0.05` 无出处，16.2 vs 16.04） |
| 出口常量/死相（出口恒 FALSE 或无置位点） | 7 | SpectroSgSmooth 码102 处置反向、MainDrive `_nRetry` 无递增、Wash `bNeedOrganicChange` 无置位 |

## 二、判重拒收 2 件（不得入库）

1. `FB_DL_RareEarthMixerSettlerSeq` ↔ 既有 `DL_Process/FB_DL_ReMixerSettlerSeq.st` —— 同设备同相序同接口，新件无新增工程价值。
2. `FC_DL_RareEarthPhaseRatioCalc` ↔ 既有 `DL_Process/FC_DL_RePhaseRatioCalc.st` —— 功能一句话相同，实现仅换偏差分级；且新件分母加 `+rMinFlow` 使相比系统性偏低（算例 2.1667，实算 1.8571）。

**存疑放行 3 件（强制改名/改委托）**：`FC_DL_RareEarthStageEfficiencyCalc`（去族前缀与既有件同名）、`FC_DL_RareEarthDistributionCalc`（`E=D/(D+O/A)` 内核重复，应委托）、`FC_DL_MethanolRefluxRatioCalc`（Underwood/Fenske 重复）。

## 三、系统性漏洞（提请写入红线）

1. **族前缀缩写绕过三道去重**：既有件用 `Re` 前缀、本批用 `RareEarth` 全称 → 名称道 100% 落空。建议去重前做族前缀规范化表。
2. **机检无「符号表闭环」**：44 件全含未声明标识符却全部通过写盘自检 → 建议 L2 硬性要求「0 未声明标识符」作为 PASS 前置。
3. **`_T*` 暂存族批量改名残留**（10 件）：建议机检 `_T[A-Z]` 前缀名必须与 VAR 区逐字匹配。
4. **EXIT_DUAL 机检**：故障分支内同一左值 ≥2 次赋值即 FAIL。

## 四、处置

44 件原件保留原位（未删、未改逻辑），副本 + 缺陷清单落 `C:\Library\_quarantine\R106\`（MANIFEST.json）。
下班次 SH-R107 派 WS-06 按「族模板一次性整改」处理 SY-1/SY-2，禁止逐件手改（同源缺陷会复发）。
