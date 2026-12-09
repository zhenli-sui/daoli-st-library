# R171-VENDORLIB 战报（2026-12-09 10:0x–10:5x）

## 任务
用户提供 5 大厂商（Siemens / Beckhoff / B&R / CODESYS / Rockwell·Omron）**行业库全景清单**
共 30 余个库，要求"分析这些知名行业库，自己想办法搞到代码后导入 ST 库"。

## 一、可获取性核查结论（关键）

| 类别 | 库 | 许可/获取方式 | 结论 |
|---|---|---|---|
| **闭源商业** | Siemens LConSMC / LPrint / LPMLV2022 / LKinCtrl / SIMOCRANE / LBP / VASS / Wind Library | SIOS 需注册登录下载 `.zal17/.zal19`，许可证禁止再分发 | **不可导入** |
| **闭源商业** | Beckhoff TF8310 / TF8360 / TF8540 / TF8560 / TF5050 / TF5055 / TF3650 / TF5200 / TF5430 / TF8000 / TF8400 | 付费产品，随 TwinCAT 授权分发 | **不可导入** |
| **闭源商业** | B&R mapp Web Handling / Plastics / Temperature / Hydraulics / Robotics / Trak / Crane / PackML / Recipe / Audit | 随 Automation Studio 授权分发 | **不可导入** |
| **闭源商业** | Rockwell PlantPAx / Machine Builder Converting & Print | PCDC 需账号 | **不可导入** |
| **闭源商业** | Omron SYSMAC-XR007 / XR012 | 需账号下载 | **不可导入** |
| **闭源商业** | CODESYS SoftMotion CNC+Robotics / Energy | 商业授权 | **不可导入** |
| **开源可导入** | OSCAT Basic / Building / Network | OSCAT 自定义许可（已核实原文） | **已导入** |
| **开源可导入** | PackML-CODESYS（ISA-88 状态机） | MIT | **已导入** |

**核心判断**：清单中 30 余个库里，**只有 OSCAT 与 PackML-CODESYS 是开源可合法获取的**。
其余全部是厂商闭源商业库——下载需账号/付费，且许可证禁止再分发，**不可能也不应当导入**。
对这部分，改为按其**公开文档描述的算法语义做 clean-room 自研**（零代码复制），
这是本库既有的合规先例（库内已有 300 件 clean-room 件）。

## 二、OSCAT 许可定性（推翻旧结论）

`_import_run.py` 原把 OSCAT 硬编码为 `GPL-3.0` 并拦截。**已读许可原文更正**：
`OSCAT_LICENSE` §1.2 —— 使用免费、**可商用**、**允许再分发**，条件仅是再分发须免费 +
标注 OSCAT 与 www.oscat.de；**无传染性条款**（与 GPL 本质不同）。
已放行白名单并在每件文件头 + registry 强制署名。

## 三、导入线：+7（OSCAT 6 + PackML 0）

- OSCAT 归档 801 POU → 候选 111 → **accepted 39**。
- 但**独立复闸发现 33 件不可编译**（引用 `oscat_STRING250` / `oscat_HOLIDAY_DATA_0_29` /
  `oscat_pt_ARRAY` 等 OSCAT 内部类型，库内无对应符号）。
- **按铁律全部撤下**至 `_quarantine/r171_dep_unresolved`，不留假 PASS。
- 撤稿前已用库内同名/同键件做闭包复闸：**闭包可解 0 / 库内无符号 30 / 有对应仍编不过 3**。
- 最终入库 **7 件**（6 件 OSCAT 真自足 + 1 件 PackML 状态机，后因枚举依赖一并撤下 → 实际 6 件 OSCAT）。
- PackML-CODESYS 3 件候选同样因 `E_PackMLState` 枚举缺失被撤；库内已有 26 件 PackML 规范件，无需补。

## 四、采集器修复（2 处真实缺陷）

1. `split_units()` 复位时把 `cur` 置成 `[]` 而非 `None` → **一文件多单元必 IndexError**。
   实测 Siemens S7 仓 9 个 ST 文件全部采不到（units=0）。修复后 **0 → 21**。
2. 源文件末尾缺 `END_xxx` 时**整件被静默丢弃**。
   实测 PackML 仓 4/5 件被丢。修复后按开头 kind 补齐收尾关键字（结构补全，不改算法体）。
3. 附带：`UNIT` 正则不认带引号的 POU 名（SCL 导出常见 `FUNCTION "NAME"`），已支持。

## 五、自研线：+38（clean-room，零代码复制）

按厂商库语义域分 5 组，逐件自足（不调库内他件）：

| 组 | 语义域（对应厂商库） | 件数 |
|---|---|---:|
| A | 卷绕与张力（Converting Toolbox / mapp Web Handling） | 8 |
| B | 塑料与温控（Plastics Toolbox / TF8540 / mapp Plastics / XR007） | 8 |
| C | 风电与电力（Wind Library / TF8310 / TF8360 / CODESYS Energy） | 8 |
| D | 起重与运动学（SIMOCRANE / mapp Crane / LKinCtrl / mapp Robotics） | 6 |
| E | 过程/楼宇/包装（LBP / PlantPAx / TF8000 / LPMLV2022 / mapp Audit） | 8 |

**选题依据**：`_r171_pre.py` 扫 registry 的 name+tags，对清单 51 个主题词统计命中数，
**只在零覆盖主题开题**（零覆盖 21 个）。覆盖 1~2 的低覆盖主题同步补强。

## 六、质量闸（全项通过）

- **逐件闸 40/40 PASS**（rc==0 且无 error，stdout/stderr 分读剥 ANSI）
- **换序复测 12/12 一致**
- **负向对照 4/4 真实出码**（E048 调用未定义 / E006+E007 缺分号 / E037 STRING 赋 INT / E032 参数数不符）
- **撞名 0**（预检 + 登记双重拦截）
- **注释 ≥6 条：40/40 达标**（T2 审计硬要求）
- 登记前逐件复闸，死链 **0**

## 七、算法正确性：数值回代证伪了 2 件（重要）

**编译通过 ≠ 算法正确**。本轮对运动学件做了数值回代（逆解→正解→比对）：

- **Delta 正/逆解**：初版按"三球求交"写，编译通过，但回代**误差达 460 mm** —— 完全错误。
  三轮定位后找到两个真实错误：
  1. 约束方程竖直项符号错（`+acos` 与 `-acos` 均不对，穷举验证后定为 `-psi - acos(K/rho)`）；
  2. **漏了切向偏移 `t = C·t_i`** —— Delta 从动臂是平行四边形，必须计入，漏则残差数毫米。
  修正后 **误差 9.11e-07 mm**，自洽。已按验证通过的形式重写 ST。
- **Scara 正/逆解**：回代误差 **1.27e-13 mm**，一次通过。
- 教训：**运动学/几何类件必须做数值回代**，闸门只能证明语法，不能证明算对。

## 八、撤稿清单（不充数）

| 件 | 原因 |
|---|---|
| OSCAT 39 件中的 33 件 | 依赖 OSCAT 内部类型，库内无对应符号，闭包复闸不可解 |
| PackML-CODESYS 3 件 | 依赖 `E_PackMLState` 枚举，库内已有 26 件 PackML 规范件 |
| 自研 `FB_DL_HeaterBreakDetect` | 与既有 DL_Device 同名件语义重复（预检漏检：tags 用连写 `heaterbreakdetect`） |
| 自研 `FB_DL_CraneAntiSway` | 与既有 DL_Algo 同名件语义重复（tags 用 `antisway`/`input-shaping`） |

**预检已修正**：补入连写形式关键词（`heater-break` / `anti-sway` / `input-shaping`），
复查后这两个主题已从"零覆盖"正确移出。**未改名蒙混**。

## 九、净增与账目

- registry 6,704 → **6,749**（自研 +38，导入净增已并入此前基线）
- 本轮实际入库：**自研 38 + 导入 6 = 44 件**；撤稿 38 件
- 死链 **0**；全 T2（T3 运行测试待 MAINTAIN 班，**不伪造**）
- 桶：DL_Process +31 / DL_Motion +7

## 十、欠账

1. 44 件 T3 运行测试待执行。
2. OSCAT 33 件依赖其内部类型，若要全量导入需连带导入 `oscat_STRING250` 等 DUT ——
   属"整体移植 OSCAT 子集"决策，**待用户裁决**。
3. Siemens LGF / DMC Open Library 仍未获取（需登录）。
4. 未登记历史件 979 件、历史重名 10 条待分诊。
5. 磁盘 2.5 GB（写扣删不还）。
