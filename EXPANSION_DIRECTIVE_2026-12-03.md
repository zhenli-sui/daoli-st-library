# 扩产新指令（创始人 2026-12-03 06:20）——平台适配层 + 闸门闭包 + C 库移植线

> **权威性**：本文件为创始人直接指令的固化文本，与 `SOURCE_HUNTING_MATRIX.md` 第 0 节铁律同级。
> **执行方式**：因矩阵文件本轮被占用锁定，本节内容待下轮收尾时由工位合并回 `SOURCE_HUNTING_MATRIX.md` 新增「## 7 扩产新指令」章节；合并前，每轮批处理开工必须先读本文件。
> **背景**：R113 战报四选一请示，创始人裁定为「②+③组合 + 全面扩产」，目标 5,000 件不下修。

---

## 一、平台适配层（Shim 层）——缺底层函数的仓，自己写底层，而不是丢弃

1. 凡编译闸门因「缺平台底层函数/类型」（E048 未解析引用、E052 Unknown type、E034 CONSTANT 修饰符等）判 FAIL 的仓，**禁止直接判真不可移植丢弃**。必须先做「缺符号归因」：把闸门报错里的 `Unknown type: X` / `Could not resolve reference to X` 全量收集，按出现频次排序；凡属平台底层语义明确、可独立定义的符号（时间基、字符串极限、复数/向量/矩阵、轴抽象、通信缓冲、字节序、日期算法等），**由 shim 工位 clean-room 自行编写平台无关实现**，再放入闸门复跑。
2. **首批 shim 已由管理层直产（2026-12-03）**，位于 `C:\Library\_Shim_Drafts\`（4 件 163 行）：
   - `GVL_DL_ShimTime.st`：T_PLC_MS / T_PLC_DT 时间基（解锁 54 处引用，R113 待裁决的 243 件时钟件由此解锁）
   - `GVL_DL_ShimTypes.st`：T_MaxString / COMPLEX / Vector_3 / Matrix / AXIS_REF / NETWORK_BUFFER 六个缺型 DUT（解锁 420+ 处 E052）
   - `FC_DL_SwapBytes.st`：字节序交换（16/32 位，解锁 16 处）
   - `FC_DL_DayOfYear.st`：年内序号算法（解锁 12 处）
   - R114 第一件事：四件走 L1→L2 闸门，过闸后登记入 registry（DL_Base）；此后所有 per-file 闸门跑批必须把 Shim 层并入编译单元（bundle 模式）。
3. shim 扩族原则：**只写「底层语义」不写「业务逻辑」**；每个 shim 头注写明平台映射表（CODESYS/TwinCAT/汇川）与 clean-room 语义出处。
4. 高频缺口优先级（R110~R113 闸门聚合）：`act/xp` 父类实例引用（288，EXTENDS 链缺失→连依赖一起收）＞ T_MaxString(220) ＞ T_PLC_MS(54) ＞ Matrix(46) ＞ IP_C/NETWORK_BUFFER/ComBuffer(66) ＞ AXIS_REF(30) ＞ COMPLEX/Vector_3(30) ＞ SwapBytes(16) ＞ DAY_OF_YEAR(12)。

## 二、编译闸门新规——主动追依赖闭包，禁止一错即停

1. per-file 闸门遇 Unknown type / Unresolved reference 时，**先在本仓 bundle 内、再在 _quarantine、再在 registry 全库做符号定位**；找到定义 POU/DUT → 自动并入编译单元重跑，而不是记 FAIL 收工。
2. 闸门报告按「根因符号」聚合输出（同符号 N 个 FAIL 只报一次根因）；根因全部处理完才允许给仓出「真不可移植」结论。
3. E048/E052 在闭包处理前的 FAIL **不计入「真缺陷」口径**，只计入「待闭包」。
4. Rehab 同规则：复建失败不许一次报错即判死，按归因 → shim/连依赖 → 复跑，最多 3 轮闭环后才可判死。

## 三、明星仓全量导入线

1. 知名度高、star 排名靠前、社区公认的 ST 库（OSCAT 全家、TcOpen、FisoThemes 族、brOscatLib 等），**视为代码质量已被社区背书，按全量导入对待**：闸门 FAIL 一律先走 shim+闭包路线，不许因个别文件报错放弃整仓。
2. 许可证红线不变：GPL/AGPL 只读思想；MIT/Apache/EPL/OSCAT 可入（致谢 + 溯源头注）。

## 四、低排名/跨平台 ST 仓改写线

1. 排名靠后、平台专有构造多的仓：Rehab 先做**架构分析**（POU 清单、依赖图、平台专有点清单），再改写为平台无关版本导入；origin 标 `mode=rewrite`，保留上游语义并记 defense_gaps。
2. TwinCAT 专有构造（`__SYSTEM`、`fbInstance.action` 链、`Tc2_xxx` 类型）改写优先级最高——23~45 处 FAIL 集中区。

## 五、C 库算法移植线（新增常驻扩产族，冲 5,000 主力）

> 把通用 C/算法库里工业常用、ST 生态缺失的功能，在产线上 clean-room 重构为 ST 版本。R115 起按班次排产，每班 8~12 件，origin=原创实现·参考公开算法描述：

| 族 | 目标组件（DL 命名） | 目录 | 说明 |
|---|---|---|---|
| 滤波器族 | FB_DL_LowPass1st、FB_DL_HighPass1st、FB_DL_BiquadIIR（低通/高通/带通/带阻参数化）、FB_DL_NotchFilter、FB_DL_MedianFilter、FB_DL_RateOfChangeFilter | DL_Algo | 带离散化说明（Ts 入参）、首扫防跳变、NaN 防御 |
| PID 族 | FC_DL_PIDAutoTuneRelay（继电反馈法）、FB_DL_PIDCascade（串级）、FB_DL_PIDGainSchedule（增益调度） | DL_Algo | 与存量 PID 抗饱和/死区/手自动口径一致 |
| 排序族 | FC_DL_SortQuick、FC_DL_SortInsert、FC_DL_SortBubble、FC_DL_SortHeap（升/降序参数） | DL_MathData | 定长数组版先做，最大公约 64 元素 |
| 查找族 | FC_DL_BinarySearch、FC_DL_ArrayFindFirst、FC_DL_ArrayFindAll | DL_MathData | 返回索引+命中标志，未命中约定 -1 |
| 数学族 | FC_DL_InterpLinear1D、FC_DL_InterpLinear2D（双线性）、FC_DL_MatrixMul/Transpose/Det（配 shim Matrix）、FC_DL_ComplexAbs/Arg/Mul（配 shim COMPLEX） | DL_MathData | 与 Shim 层类型联动 |
| 数据处理族 | FC_DL_Histogram、FC_DL_LinearRegression（最小二乘）、FC_DL_StatsSkewKurt | DL_MathData | 补齐统计面 |
| 自动控制族 | FB_DL_LeadLagComp、FB_DL_SmithPredictor（大滞后补偿）、FB_DL_FeedForwardComp | DL_Algo | 控制算法面扩容 |

合规留痕：每件头注写明参考的公开算法描述（教科书算法名/公开规范），严禁复制 C 源码行；C 库只作「功能缺口清单」用途。

## 六、供应池结构修正（R113 卡点采纳）

1. `st_repo_queue` 加 `--max-kb` 上限（建议 2000KB），优先小而纯的 ST 仓；大仓（>8MB）仅对点名仓走 codeload 定向。
2. 恢复自研工位：第五节的 C 库移植族即自研主粮；Import 班次与自研班次并行排产。
3. 1,235 件散件清账照旧，但先跑闸门闭包再清账，预计散件可回收率显著上升。

---
*落款：创始人管理中枢 ｜ 2026-12-03 06:20 指令 ｜ 待下一轮收尾合并回 SOURCE_HUNTING_MATRIX.md §7*
