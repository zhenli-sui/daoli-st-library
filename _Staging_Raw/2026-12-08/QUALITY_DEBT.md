# IMPORT-v2 质量欠账（2026-12-08 08:3x）

按标准附录 A.5：导入件先记 T1，30 天内补到 T2。本批 **143 件全部 T1**，
缺的是「参数说明 + 调用示例 + 扫描周期/环境兼容」三项里的后两项（溯源与参数名已有）。

## 欠账清单（按子库）

### DL_Base（67 件，来自 aixocat / MIT）
需要补：① 每个 VAR 的参数含义（当前只有名字）② 一段可执行调用示例 ③ 扫描周期说明。
处理方式：`catalog_gen.py --only DL_Base` 自动补参数表与示例骨架，人工复核数字。

### DL_Motion（76 件，来自 SRCI_CLIENT_PLC / MIT）
同上；机器人运动库额外需要：单位说明（mm / ° / s）、坐标系约定、与 PLCopen Part 1 的对应条款。

## 本批已具备
- 溯源：`origin.mode=imported-oss`、`source`、`license=MIT`、`upstream_name`、`deps`、`ref_tag=IMPORT-v2` 齐全。
- 文件头：上游仓库、原 POU、许可证、装配说明、DUT 内联数量、闭包依赖。
- 编译：143/143 逐件独立复闸通过（`_verify_import.py`，含 ANSI 剥离与 400 B 体积双检）。

## 已撤下（不入账）
6 件复闸不合格 → `_quarantine/import_v2_bad/`（TcoCoordinatesAreEqual、SrciCombineHalfSints、
Axc2FTProfile、Axc2CLICK 等），原因：E048 缺同仓常量/函数，闭包无解。

## 期限
2027-01-07 前补到 T2，逾期按 A.5 从独立语义中扣除。

## 2026-12-08 R158 MIXED（11:2x）
- 本班无新增 T1 欠账（A 段 accepted=7 未入库，未登记即无 T1 条目）。
- 新增 22 件自研均 T2：缺 T3 运行测试（含边界用例），30 天内由 MAINTAIN 班补。
- **新暴露：oss_batch 的 accepted 与 INDEX_REGISTRY 登记脱钩**，accepted=7 全部停在 _import_work，未产生 registry 条目。修好前导入线净增恒为 0。

## 2026-12-08 R159 MIXED（11:4x）—— 脱钩已修复
根因：登记前「逐件独立复闸」只编单文件，而 accepted 全是闭包件（self=0），
单文件必报 E048/E052 → verified 清空 → 登记块整段跳过。已改为**带依赖闭包一起编**。
本轮 A 段 accepted=6 全部真正入库（registry 5,431→5,437）。

### 本班新增 T1（导入 6 件，逐条记缺什么）
| 名称 | 类别 | 缺什么 |
|---|---|---|
| FB_DL_Axc2FTProfile | DL_Motion | 缺调用示例与扫描周期；上游 FT_PROFILE |
| FB_DL_Axc2CLICK | DL_Motion | 缺调用示例；上游 CLICK（上升沿单脉冲） |
| FC_DL_Axc2MD5TOSTRH1 | DL_Motion | 缺参数说明与示例；上游 MD5_TO_STRH_1 |
| FC_DL_Axc2SHA1TOSTRH1 | DL_Motion | 缺参数说明与示例；上游 SHA1_TO_STRH_1 |
| FC_DL_SrciCombineHalfSints | DL_Motion | 缺参数说明与示例；上游 COMBINEHALFSINTS |
| FC_DL_TcoCoordinatesAreEqual | DL_Device | 缺参数说明与示例；上游 COORDINATESAREEQUAL |

注：上述 6 件此前被列入 `_quarantine/import_v2_bad/`，本轮闭包复闸通过后重新入库，
需人工确认与隔离区同名件不重复计数（已核：registry 内各 1 条）。

### 本班自研 30 件
无 T1。30 件含溯源/参数/示例/扫描周期/环境，达 T2；T3 需运行测试，本班未执行，**不记通过**。

## R160（2026-12-08 13:0x）导入件 T1 欠账
| 名称 | 子库 | 缺什么 | 期限 |
|---|---|---|---|
| FB_DL_BasgCHTTPMESSAGE | DL_Device | 缺 T2 三要素：参数说明逐条注释、调用示例、运行环境声明（溯源已有，MIT/BASG-Support） | 30 天内补 |

- 本班自研 12 件均为 T2（溯源+参数注释+示例+兼容+扫描），无需补 T2；其 T3 运行测试仍待 MAINTAIN 班。


## R162（2026-12-08 14:2x）MIXED v4：A 段导入 + B 段自研三包
### 本班新增 T1（导入件）：**0 件**
A 段 `_import_run.py --apply` 20 仓 candidates 425 / accepted 0，未产生登记件，故无新增 T1。
卡点：86 仓池可移植件耗尽（OOP / 重复 / 过短 / 缺 OSCAT 全局常量），属结构不可导入。

### 本班新增 T2（自研 48 件）——缺 T3 运行测试
| 包 | 件数 | 缺什么 |
|---|---:|---|
| B4 协议帧层（CC-Link IE TSN / CiA402 / EtherCAT FoE / OPC UA PubSub / MQTT5） | 16 | T3 在环验证 + 协议栈对接实测 |
| B5 诊断维护层（轴承特征频率 / DGA / FTA / 健康指数） | 16 | T3 运行测试 + 与厂家数据比对 |
| B7 行业薄层（食品 / 包装 / 储能 / 物流） | 16 | T3 运行测试 + 工艺参数现场标定 |

以上 48 件均已过静态编译闸（rc=0、无 error、换序 24/24 一致），T3 一律记「待执行」，不记通过。
# QUALITY_DEBT · 2026-12-08 · R163

本班新增 T1：**0 件**（A 段 accepted=0，B 段 48 件全部按 T2 交付头写出：溯源+参数逐条注释+调用示例+运行环境）。

## 待补 T2 的历史 T1（累计 1,435 件，非本班产生）
- 主体为 IMPORT 线早期批次（oss_batch 登记时未带参数注释），本轮无新增欠账。

## 待补 T3（运行测试）
- R163 新增 48 件：待 MAINTAIN 班执行实物/在环测试后升 T3，禁止直接改档。


## R164（2026-12-08 23:55）新增欠账

### 待补 T2 的 T1 导入件
- **本班无导入件**（A 段 accepted=0），**无 T1 记账**。

### 本班 20 件自研件：已 T2，欠「已执行测试记录」升 T3
- 半导体封测包 10 件、酿造发酵包 10 件，登记 `_t=T2`。
- 每件已写验收向量 V1~V8，但**测试状态一律「待执行」**，未执行、未升 T3。
- 待 MAINTAIN 班逐件送在环/实物测试后方可升 T3，禁止直接改档。

### 本班修复的既有件欠账
- `FB_DL_SemiconductorLeadTrimFormSeq`（本班新件）：超时锁存逻辑已修正并复闸，
  无遗留欠账，仅欠测试执行记录。
