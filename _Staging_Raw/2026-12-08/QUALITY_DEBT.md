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
