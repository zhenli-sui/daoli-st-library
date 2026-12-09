# R170-PLCFIELD 战报 · 面向工控 PLC 现场场景 240 条清单

**时间**：2026-12-09 09:5x ｜ **轮次**：R170-PLCFIELD ｜ **口径**：独立语义

## 一、结果

| 指标 | 前 | 后 | 变化 |
|---|---:|---:|---:|
| registry | 6,550 | **6,704** | +154 |
| 独立语义 | 5,942 | **6,096** | **+154** |
| 死链 | 0 | **0** | 0 |
| T2 可用 | 3,394 | **3,548** | +154 |

桶分布：B3 +51（控制·运动·顺序控制）／B2 +34（数学·工程计算）／B4 +31（通信·报文组帧）／
B5 +29（报警·诊断）／B1 +7（基础数据结构）／B6 +2（产线组件）。

目录：DL_Process 83 ｜ DL_MathData 34 ｜ DL_Comm 30 ｜ DL_Algo 7。

## 二、清单 240 条中 86 条已在库内 —— 逐条核签后复用，未重写

R169-CLIBS 刚入库的 300 件与本清单大面积重叠。撞名核查结论：

- 清单 240 条 → **registry 已存在 86 条**，真正需新生成 **154 条**。
- 86 条逐条签名比对（`_r170_sigcheck.py`）：
  - **84 条签名一致**（其中 15 条仅 VAR_INPUT / VAR_IN_OUT 声明先后不同，ST 语义等价）。
  - **2 条仅参数名不同**：`FC_AbsDint` 库内为 `iVal`（清单 `diVal`）、`FC_AbsLreal` 库内为 `rVal`（清单 `lrVal`）。类型、方向、语义完全一致。
- 按铁律**未覆盖既有件**、未改名蒙混，这 86 条直接复用。

## 三、本轮技术突破：IEEE 754 真位模式（推翻 R169 的降级结论）

R169 曾把清单里的位模式互转件降级为**数值转换**（3.14→3），理由是「ST 无联合体/指针」。

本轮实测：RuSTy **确实不支持 `UNION`**（`TYPE ... UNION` 报 E007/E006），但**算术法位模式编解码完全可行**：

- 解码：拆符号位 / 8 位阶码 / 23 位尾数，用整数次幂循环累乘还原（`2^(e-127)`），非规格化数按 `e=-126` 处理，阶码全 1 判 NaN/Inf。
- 编码：规格化到 `[1,2)` 后取尾数 `ROUND((norm-1)*2^23)`，尾数进位时阶码加 1，指数越界（全 0 或 ≥255）输出全 0 并返回 FALSE。

因此本轮 **10 件 IEEE 754 件是真正的位模式实现**，不是数值转换：

`FC_WordsToReal_ABCD` / `FC_WordsToReal_CDAB` / `FC_RealToWords_ABCD` / `FC_RealToWords_CDAB` /
`FC_PackRealToBytesBE` / `FC_PackRealToBytesLE` / `FC_UnpackRealFromBytesBE` / `FC_UnpackRealFromBytesLE`
（另 2 件 `FC_PackDintToBytes*` / `FC_UnpackDintFromBytes*` 为整型位操作，天然精确）。

## 四、RuSTy 平台限制（实测）

| 项 | 结论 | 处置 |
|---|---|---|
| `UNION` | **不支持**（E007/E006） | 改算术法 IEEE 754 |
| `VAR_OUT` | **不支持**（E007） | 统一写同义词 `VAR_OUTPUT`（实测可用，含数组型输出） |
| `SHL`/`SHR` 接 `UDINT` | **不支持**（E062 非 ANY_BIT） | 故障码 3 件改走 `DWORD` 中转 |
| `WORD_TO_INT` 裸名赋值 | 解析为变量（E037） | 解包件改 `DINT_TO_INT(DWORD_TO_DINT(dwV))` |
| `VAR_OUTPUT` 数组参数 | **支持** | 布尔拆解、数组互转件直接用 |

**清单写法适配（不算语义降级）**：清单中的 `VAR_OUT` 在 RuSTy 必须写作 `VAR_OUTPUT`，二者是同义词，接口语义不变。

## 五、质量闸

- 逐件 `plc --check`：**154/154 PASS**（rc==0 且 stdout+stderr 剥 ANSI 后无 error 行）。
- 换序复测（stub 与源文件对调）：**24/24 一致**。
- 负向对照：**4/4 真实出码被拒**（E048 未声明变量 / E006 缺分号 / E037 STRING 赋 INT / E048 调用未定义函数）。
  沿用 R169 判据——**只看编译器出码，不带体积条件**，避免「假拒」。
- 撞名：**0**（registry 既有件 0 / 磁盘非本轮件 0 / 本轮内部 0）。
- 登记前**逐件独立复闸** 154/154（沿用 R159 教训：批量闸会假 PASS）。

## 六、设计取舍

- **状态件无状态化**：迟滞、滤波、锁存、边沿、计时类件全部要求调用方自持上周期状态（`VAR_IN_OUT` 显式传入），件内回写。清单签名已如此，遵循。
- **队列/栈指针显式化**：FIFO 用 `iHead`/`iTail`/`iCount` 三参数，容量由 `iCap` 传入。满队/空队**拒绝操作并返回 FALSE**，不静默丢数据。
- **报警字安全侧**：`FC_InterlockCheckAll` 数量越界返回 FALSE（拒绝放行）；`FC_ParamBoundsCheckReal` 上下限配置颠倒也判非法。
- **急停复位次序**：`FC_EstopLatchCheck` 要求回路先恢复闭合、复位边沿才生效，杜绝带故障复位。
- **计数封顶**：周期计数封顶 DINT 上限、卡死检测计数封顶 32767，均不翻转。
- **PID 微分对 PV**：`FC_PidDerivativeOnPvStep` 仅对测量值求导，设定值阶跃不产生微分冲击。

## 七、欠账

- 154 件 **T3 运行测试待执行**（测试状态一律标「待执行」，未伪造）。
- 未登记 979 件、历史重名 10 条待分诊（与上轮一致，未新增）。
- OSCAT 39 件仍待用户决策方案 A/B/C。
- Siemens LGF、DMC Open Library 需登录下载，仍未获取。

## 八、文件

- 战报：`_Staging_Raw/2026-12-09/BATTLE_REPORT_R170_PLCFIELD.md`
- 清单：`r170_manifest.json`（154 件）｜ 负向记录：`r170_negative.json`
- 工具：`_r170_names.py`（清单名表）、`_r170_sigcheck.py`（已存在件签名比对）、
  `_r170_w.py`（写盘器）、`_r170_g1.py`/`g2a`/`g2b`/`g3a`/`g3b`/`g4`/`g5a`/`g5b`（8 个生成器）、
  `_r170_verify.py`（全量核验）、`_r170_register.py`（登记）
