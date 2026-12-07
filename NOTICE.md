# NOTICE — 第三方来源与合规声明

本代码库以 MIT 许可证发布（见 LICENSE）。本文件汇总所有借用了外部思想、接口或代码的组件族，作为开源发布的合规底账。

## 合规分级口径

| 分级 | 含义 | 处理方式 |
|---|---|---|
| 绿区 | MIT / Apache / BSD 等宽松许可 | 可改写，保留原始版权声明，在本文件登记 |
| 黄区 | OSCAT 自有许可、EPL、文档版权 | 借接口与算法思想，独立实现（clean-room），文件头致谢并登记 |
| 红区 | GPL / AGPL / 闭源（西门子、罗克韦尔等） | 只借分类/参数域/命名组织，零代码行复用，仅登记提取点 |

## AUTHOR-R142（2026-12-04）— 全自研原创，无外部代码行

本班 30 件（EtherNet/IP CIP 服务层 10 / 测试判定与激励调度 10 / 生物制药上游 10）均为 clean-room 独立实现，
未复制任何第三方源码。所依据的公开规范与手册已在各文件头「溯源」段逐件列明：
ODVA《The CIP Networks Library Vol 1（Common Industrial Protocol）》第 3-3 / 3-5 节，
《生物反应工程原理》（化学工业出版社）第 4~6 章、《生物分离工程》（化学工业出版社）第 3~5 章，
Van't Riet (1979) Ind. Eng. Chem. Process Des. Dev. 18(3) kLa 关联式，
Cytiva《Protein Purification Handbook》第 6 章、Merck Millipore UF/DF 技术手册，
IEC 61131-3 边沿/状态机语义、IEC 60770（变送器死区）、ISA-18.2（事件记录环）、ISA-88（阶段停留时间）、
ICH Q5A(R1) 低 pH 灭活原则、JJF 1059（不确定度分量叠加）。
以上均为公开标准/规范文本，仅借其口径与判据，代码为自研。

## AUTHOR-R140（2026-12-04）— 全自研原创，无外部代码行

本班 30 件（Modbus-TCP MBAP 事务层 10 / 矿山井下通风排水 10 / 半导体后道封测 10）均为 clean-room 独立实现，
未复制任何第三方源码。所依据的公开规范与手册已在各文件头「溯源」段逐件列明：
Modbus Application Protocol V1.1b3、Modbus TCP/IP Implementation Guide V1.0b、RFC 9293、
《煤矿安全规程》(2016)、GB 16423-2020、GB 50451-2019、MT/T 1152、MT/T 421、GB 8918、
IPC/JEDEC J-STD-020E、J-STD-033D、J-STD-029、JESD22-B117A、JESD22-B112A、JESD51-1/-14。
以上均为公开标准/规范文本，仅借其口径与判据，代码为自研。

## AUTHOR-R138（2026-12-04）— 全自研原创，无外部代码行

- 30 件全部 origin.mode = original-author，许可证 MIT，无上游 POU、无仓库副本、无 shim。
- 依据的公开标准（仅借条款与参数语义，零代码复用）：
  - SAE J1939-21 / -71 / -73 / -81（标识符与 PGN、TP.CM/TP.DT、参数组、DM1/FMI、NAME 仲裁）
  - ASHRAE 135-2020（MS/TP 帧与令牌、BVLL、对象标识、APDU、COV、priority-array）、ISO 3309
  - ISA-18.2-2016 / IEC 62682（报警关联、抑制、交接）、ISO 14224 / EN 13306（维修有效性、工单）、
    IEC 60204-1（再启动保护）、Pearl《Causality》（do-演算反事实）

## AUTHOR-R125（2026-12-03）— 全自研原创，无外部代码行

本节 30 件由道莅自研工位 clean-room 实现，`origin.mode=original-author`，**非衍生作品**，
不含任何上游源码行、不含上游接口逐字复制。所引条文仅用于确认定义与参数域：

| 件组 | 件数 | 依据条文 | 许可 |
|---|---:|---|---|
| MQTT 报文字节层（DL_MathData） | 10 | OASIS MQTT 3.1.1 §2.2 / §3.1 / §3.9 / §4.4 / §4.7 | MIT |
| 维护与可靠性计量（DL_Device） | 10 | ISO 14224 / IEC 60300-3-11 / ISO 13374 / IEC 60050-191 / EN 13306 / SEMI E10 | MIT |
| 配电与备自投（DL_Process） | 10 | IEC 60947-6-1 / DL/T 5153 / GB 50062 / GB/T 12325 / GB/T 15945 / GB/T 1094.5 / GB 50054 | MIT |

说明：MQTT 3.1.1 为 OASIS 公开规范；上列 IEC/ISO/GB 标准为公开标准的条文级引用，未获取、
未复制任何标准正文文件，也未复制任何开源实现的源码行。文件名与 POU 名均为自命名，不含上游标识。

## AUTHOR-R122（2026-12-03）— 全自研原创，无外部代码行

本节 30 件由道莅自研工位 clean-room 实现，`origin.mode=original-author`，**非衍生作品**，
不含任何上游源码行、不含上游接口逐字复制。依据的公开标准条文（仅借鉴其定义与参数域，代码为独立设计）：

| 件组 | 件数 | 依据条文 |
|---|---:|---|
| Modbus 数据层（B4） | 10 | Modbus Application Protocol Specification V1.1b3 §4.3 数据模型 / §6 各功能码 PDU / §7 异常码 |
| 报警优先级与首出（B5） | 10 | IEC 62682 §7~§10（优先级、延时、死区、抑制、确认、记录）；ISA-18.2；NFPA 79 停机指示；IEC 60050-191 / SEMI E10（运行时长与启动次数） |
| 水处理加药与泵站（B7） | 10 | GB 50013（给水设计·加药与清水池）；GB 50014（排水设计·活性污泥与曝气）；CJJ 58（供水厂运行维护）；CJJ 60（污水厂运行）；GB 50265（泵站设计）；GB 5749（余氯限值）；GB/T 3216、GB 19762（泵效率与能效）；HJ 2006（混凝与污泥） |

许可：MIT。对外表述须为「自研 + 导入混合库」，本节 30 件属自研部分。


## 已使用的来源族

| 来源 | 许可证 | 分级 | 使用方式 |
|---|---|---|---|
| IEC 61131-3 标准语义（T0 防御性包装族） | 标准（引用语义，非代码） | — | 委托平台内建函数，外围加错误码/钳位/文档，标注「道莅防御性实现」 |
| 西门子 LGF / LBP 库 | 闭源 | 红区 | 仅借分类骨架与参数域，代码 clean-room 重写 |
| Rockwell AOI 手册 | 闭源 | 红区 | 仅借封装范式与粒度 |
| PLCopen TC2/TC3/Motion 语义 | 规范 | — | clean-room 重写状态机 |
| PackML / ISA-88 / ISA-18.2 / NE107 | 规范 | — | 规范骨架实现 |
| OSCAT Building / Basic | OSCAT 自有许可（免费，需致谢） | 黄区 | 借接口与算法思想，独立实现，逐件致谢 |
| dsp-public-cookbook（R62 BiquadFilter 参考） | 宽松开源 | 绿区 | 算法参考，独立实现 |
| TcOpen / PLCnext / CODESYS Forge | MIT / 各异 | 绿/黄 | 逐件判定后改写或 clean-room |

## 溯源承诺

1. 每件组件在 `INDEX_REGISTRY.json` 携带 `provenance` 字段（mode=original / cleanroom / rewrite）。
2. 绿区改写件保留原始版权头并在本文件登记。
3. 红区来源零代码复用；任何疑似复制即回滚重写。
4. 发布前执行「溯源覆盖率 = 100%」断言。

---
*本文件由结构改造（2026-11-21）建立，随入库来源增量维护。*

## 开源导入族（2026-12-02 起，IMPORT-v1）

自 IMPORT-v1 起，本库由「纯自研」转为「自研 + 开源导入」混合库。导入件的 `origin.mode=imported-oss`，
文件头保留上游组件名、仓库 URL、commit 与许可证，`function_tags` 标 `import-v1` / `oss/<lib>`。

| 上游 | 仓库 | 许可证 | 导入件数 | 导入方式 |
|---|---|---|---|---|
| OSCAT Basic（Toni Kucic 移植版） | https://github.com/tkucic/brOscatLib | MIT | 244（首批，2026-12-02） | 声明(.fun)+实现体(.st)+TYPE(.typ) 三合一装配，仅做命名规范化（`FC_DL_Osc*` / `FB_DL_Osc*`），算法实现保持上游原样 |

版权归上游作者，按 MIT 条款使用；道莅仅做接口与命名规范化，未声明为自研原创。

## 第二批开源导入（2026-12-03，SH-R107）

| 上游 | 仓库 | 许可证 | 件数 | 说明 |
|---|---|---|---|---|
| OSCAT Basic/Build/Network（B&R 移植） | https://github.com/tkucic/brOscatLib | MIT | 391 | 声明/实现/TYPE/常量四合一装配 + 依赖内联 |
| AixOCAT（RWTH-EBC 楼宇自动化） | https://github.com/RWTH-EBC/AixOCAT | MIT | 404 | TwinCAT POU 抽取 + 仓库内依赖内联 |
| FisoThemes 系列 | https://github.com/fisothemes/* | MIT | 64 | TwinCAT 定时器/容器/控制工具箱 |
| SRCI_CLIENT_PLC | https://github.com/ThorstenBrach/SRCI_CLIENT_PLC | MIT | 14 | 机器人指令接口 |
| TcOpen | https://github.com/TcOpenGroup/TcOpen | MIT | 17 | 应用框架 |
| OC_TwinCAT_Core | https://github.com/OpenCommissioning/OC_TwinCAT_Core | BSD-3-Clause | 8 | 开源调试框架 |
| twincat-tools / TcMatrix / 其它 | 见各文件头 | MIT | 9 | |

全部导入件：`origin.mode=imported-oss`，文件头逐件记录上游仓库、原 POU 名、许可证；
仅做命名规范化、依赖/TYPE/常量内联与可移植性改写（SHL/SHR 非 ANY_BIT → 乘除 2^n），
算法实现保持上游原样。版权归上游作者，按各自许可证条款使用。

## 第三批开源导入（2026-12-03，SH-R108）

| 上游 | 仓库 | 许可证 | 件数 | 说明 |
|---|---|---|---|---|
| FisoThemes Common Library | https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT | MIT | 60 | 通用工具库 |
| truST Platform（OSCAT 重写版） | https://github.com/johannesPettersson80/trust-platform | Apache-2.0 | 25 | 剥离 NAMESPACE/USING 外壳后入库 |
| AixOCAT（隔离区复建救回） | https://github.com/RWTH-EBC/AixOCAT | MIT | 25 | 裁决层等价变换后通过 |
| SRCI_CLIENT_PLC | https://github.com/ThorstenBrach/SRCI_CLIENT_PLC | MIT | 14 | 机器人指令接口 |
| lcls-twincat-motion / -vacuum | https://github.com/pcdshub/* | BSD-3-Clause（SLAC 变体，保留版权声明） | 10 | 加速器运动/真空控制 |
| FisoThemes Retentive-Timers / Error-Lib / Dynamic-String / Dynamic-Collections | https://github.com/fisothemes/* | MIT | 10 | |
| TwinCAT_3_Lib / twincat-tools / 双轴协调 / 其它小库 | 见各文件头 | MIT | 8 | |

许可证判定规则（红线）：仅接纳 MIT / Apache-2.0 / BSD-2/3 / ISC / MPL-2.0 / EPL-2.0 / CC0 / Unlicense；
**无 LICENSE 文件的仓库一律拒绝导入**（如 ZigaLibs）。隔离区中依赖 TwinCAT 系统函数（`T_PLC_MS`、`Tc2_System`）、
指针语义（`ACCESS ADR`）的组件不导入，留证于 `_quarantine`。

## 平台依赖性说明（2026-12-03 起）

部分导入组件调用 **TwinCAT 系统函数**（`T_PLC_MS` / `T_PLC_US`，定义在 `Tc2_System`），
其毫秒/微秒计数器为平台提供、无 IEC 61131-3 标准等价物。编译裁决时仅补 `{external}` **声明**
（不提供实现、不替代语义），因此这些组件：

- 在 TwinCAT / CODESYS 目标上可直接编译运行；
- 在其他运行时上需自行提供等价系统函数；
- registry 中标记 `platform=TwinCAT`，**不得计入「跨平台可移植」口径**。

当前受影响件数：57（RHB110c 38 + RHB110e 19）。

**库性质声明：本库为「自研（约 71%）+ 开源导入（约 29%）」混合库，不得对外宣称全部自研原创。**

### 第四批（R109 · 2026-12-03，+292 件）
| 上游仓库 | 许可证 | 入库件数 | 前缀 |
|---|---|---|---|
| https://github.com/cangkui/AutoPLC | MIT | 271 | APLC |
| https://github.com/ControlForge-Systems/controlforge-structured-text | MIT | 9 | CFST |
| https://github.com/RedRockControls/tcl_BaseClasses | MIT | 8 | TCLB |
| https://github.com/Technical-Software-Solutions/twincat-tools | MIT | 4 | TSTW |

导入件文件头均标注上游仓库 / 原 POU 名 / 许可证；origin.mode = imported-oss。本库为自研 + 开源导入混合库，不得对外称全部自研原创。
已拒绝（无 LICENSE 或非白名单）：无。

### 第五批（R113 · 2026-12-03，+17 件）
| 上游仓库 | 许可证 | 入库件数 | 前缀 |
|---|---|---|---|
| https://github.com/SionVerhoef/twincat-st | MIT | 17 | SVST（DL_Base） |

同批试收但 0 容器件（不计入本库）：Aliazzzz/OOP-Concept-Examples-in-CODESYS-V3（UNLICENSE，0 候选）、
StefanHenneken/Blog-2020-03-Abstract-Sample03 与 Blog-2021-05-DIP-Sample01（BSD-2-Clause，均仅 PROGRAM/INTERFACE）、
GiuseppeGambacorta/PLC-Standard-Library-for-Arduino、jisotalo/iec-61131-3、nandibrenna/Beremiz4uC、
gotwincat/twincat、hilch/MyIECChecks、FellowWithLaptop/FB_CaseStateMachine（均 0 候选或仅 PROGRAM）。

### SHIM-R114 · 平台适配层（clean-room 原创，非 OSS 导入）

来源：道莅 shim 工位自写（依据创始人 2026-12-03 扩产指令 §1），非上游代码，MIT。

| 组件 | 用途 | 平台映射 |
|---|---|---|
| FC_DL_PLC_MS | 系统毫秒时基实体（UDINT） | CODESYS SysTimeGetMs / TwinCAT Tc2_System / 汇川 SysTime |
| FC_DL_T_PLC_DT | 系统日历时钟实体（DT） | CODESYS SysTimeRtc / TwinCAT / 汇川 |
| GVL_DL_ShimTypes | T_MaxString / COMPLEX / Vector_3 / Matrix / AXIS_REF / NETWORK_BUFFER 六型 | 纯 IEC 类型组合 |
| FC_DL_SwapBytes | 16/32 位字节序交换 | 无内建平台直用 |
| FC_DL_DayOfYear | 年内序号 1..366（含闰年规则） | 无内建平台直用 |

说明：以上为**底层语义实现**，不含业务逻辑；与「空壳桩」性质不同，均可独立编译执行（闸门 5/5 PASS）。

### C-PORT-R115 · C 库算法移植线（clean-room 原创，非 OSS 导入）

来源：道莅自研工位 clean-room 重构（依据创始人 2026-12-03 扩产指令 §5），
参考对象为**公开算法描述**（数字滤波教科书标准式、RBJ Audio EQ Cookbook 二阶节系数式、
经典排序/查找算法定义、分段线性插值定义），**未复制任何 C 源码行**，MIT。

| 组件 | 目录 | 参考公开算法描述 | 闸门 |
|---|---|---|---|
| FB_DL_LowPass1st | DL_Algo | 一阶 RC 低通后向欧拉离散化 a=Ts/(T+Ts) | L2 PASS |
| FB_DL_HighPass1st | DL_Algo | 一阶 RC 高通 y=a(y+x-x1)，a=T/(T+Ts) | L2 PASS |
| FB_DL_BiquadIIR | DL_Algo | RBJ Cookbook 二阶节（LP/HP/BP/BR），双线性预畸变 | L2 PASS |
| FB_DL_MedianFilter | DL_Algo | 滑动窗口中值（环形缓冲+插入排序取中位） | L2 PASS |
| FC_DL_SortInsert | DL_MathData | 插入排序（稳定，定长 64） | L2 PASS |
| FC_DL_SortBubble | DL_MathData | 冒泡排序 + swapped 提前收敛 | L2 PASS |
| FC_DL_SortHeap | DL_MathData | 堆排序 Floyd sift-down（迭代无递归） | L2 PASS |
| FC_DL_BinarySearch | DL_MathData | 二分查找（未命中 -1，容差可配） | L2 PASS |
| FC_DL_ArrayFindFirst | DL_MathData | 顺序查找首命中（支持起查位） | L2 PASS |
| FC_DL_InterpLinear1D | DL_MathData | 分段线性插值（单调性校验、越界钳位） | L2 PASS |

合计 10 件，L1/L2 双闸全过，独立复核（直调 plc.exe）+ 负向对照 2/2 命中。
另：`FB_DL_MedianFilter` 原记录仅为 Siemens LGF 分类骨架（零代码、文件不存在），
本轮以 clean-room 实体接管同名，原记录归档于 `registry.superseded`。

## C-PORT-R118（2026-12-03）| clean-room 算法移植第二批 20 件

本批 20 件为道莅自研工位 clean-room 重构，**非上游源码导入**：仅参考公开算法描述
（教科书算法名 / 公开规范），头注逐件写明参考出处，未复制任何 C/Fortran 源码行。
许可证：MIT（道莅自有实现）。

- DL_Algo 8：FB_DL_ExpSmoothing（指数平滑，Brown 1959）、FB_DL_PeakHold、
  FB_DL_RmsMeter（滑动 RMS，O(1) 递推）、FB_DL_DeadBand（带回差）、
  FB_DL_FirstOrderLag（PT1 零阶保持精确离散）、FB_DL_PIDBumpless（无扰切换 PI）、
  FB_DL_Butterworth2nd（预畸变双线性变换）、FB_DL_ZeroCrossingDetector（滞环测频）
- DL_MathData 12：FC_DL_MatrixSolve（LU 部分主元）、FC_DL_MatrixNorm、FC_DL_MatrixRank、
  FC_DL_PolyEval（Horner）、FC_DL_PolyRootsQuad（q-formula 稳定求根）、
  FC_DL_StatsMeanVar（Welford）、FC_DL_StatsCorrelation（Pearson）、FC_DL_MapRange、
  FC_DL_SortMerge（迭代归并）、FC_DL_ComplexPow（快速幂，bundle 依赖 COMPLEX）、
  FC_DL_ArrayFindNearest、FC_DL_InterpHermite1D（三次 Hermite）

闸门口径：stub + GVL_DL_ShimTypes 并入编译单元（per-file-bundle），20/20 rc=0 无 error；
按铁律 3 独立命令复核 8 件 + 2 组负向对照（截断 END_FUNCTION_BLOCK、注入未定义符号）。

## C-PORT-R119（2026-12-03）· 原创实现，非开源导入

本轮 26 件（DL_MathData 16 / DL_Algo 10）均为道莅自研工位 clean-room 重构，origin.mode=original-cport，
许可 MIT。算法思想来源于公开教科书与公开规范（CRC-32/ISO-HDLC、Gray code、Shell sort、Hampel MAD、
principal logarithm、Åström & Hägglund PID 结构、jerk-limited profile 等），**未复制任何第三方源码行**，
不含任何上游仓库代码，故不构成对上游的衍生作品，也无需随附上游许可证副本。
对外表述：本库为「自研 + 开源导入」混合库，本轮 26 件属自研部分。

## C-PORT-R120 (2026-12-03) - 原创实现，非开源导入

本轮 30 件（DL_MathData 20 / DL_Algo 10）均为自研工位 clean-room 重构，origin.mode=original-cport，许可 MIT。
算法思想来源于公开算法描述与公开规范（CRC-16/XMODEM、CRC-8/MAXIM、BCD 编码、Hamming 重量、
循环移位、复数代数与主值平方根、解析几何线与线段求距、欧几里得算法、梯形积分、
标量卡尔曼滤波、Holt 双参数指数平滑、三冲量给水控制、理想气体温压补偿、PWM 时基累加、
零阶保持、微分先行 + 一阶滤波、加速度受限速度规划），未复制任何第三方源码行。
其中 MatrixDiag / MatrixSymmetrize / Complex* 依赖 DL_Base/GVL_DL_ShimTypes（SHIM-R114）类型，
闸门以 per-file-bundle 方式并入编译单元，registry 已记 bundle 字段。
对外表述：本库为「自研 + 开源导入」混合库，本轮 30 件属自研部分。

## AUTHOR-R126 (2026-12-03) - 原创实现，非开源导入

本轮 30 件（DL_MathData 10 / DL_Process 10 / DL_Device 10）均为自研工位 clean-room 实现，
origin.mode=original-author，许可 MIT。知识来源为公开标准与规范条文：
SAE J1939-21/71、ISO 11898-1、Vector DBC 文件格式说明（CAN 帧位域与复用）；
GB/T 19964、NB/T 32004、IEC 61724-1、IEC TS 62804-1（光伏监测/降额/PID）；
IEC 60381-1、IEC 60770、IEC 60751、ISO 4064、OIML R76、IEC 60534-1、ISO 15552、
GB/T 3216、ISO 9906、IEC 61508-3 附录、NAMUR NE 43（传感器与执行器仿真、故障注入）。
**未复制任何第三方源码行**，不含上游仓库代码，不构成对上游的衍生作品。
对外表述：本库为「自研 + 开源导入」混合库，本轮 30 件属自研部分。

## AUTHOR-R127（2026-12-03 · 30 件）

本轮 30 件（DL_Process 20 / DL_Device 10）均为自研工位 clean-room 实现，
origin.mode=original-author，许可 MIT。知识来源为公开标准与规范条文：
GB/T 24533（锂电涂布/极片工序与外观）、质量守恒与欧拉带传动摩擦公式、
干燥动力学（分区蒸发负荷）、匀变速位移公式（接带升降速损失）、粉末压实与回弹；
GB/T 18451.1、IEC 61400-1、IEC 61400-12-1（偏航/变桨/功率特性/湍流与阵风载荷）、
IEC 62548（储能部件监测）、结构动力学 1P/3P 共振避让；
ISA-18.2（报警分级、确认与消音语义）、GB/T 21109（安全仪表旁路与冗余）、
ISO 13374（状态监测与退化趋势）。
**未复制任何第三方源码行**，不含上游仓库代码，不构成对上游的衍生作品。
对外表述：本库为「自研 + 开源导入」混合库，本轮 30 件属自研部分。

### AUTHOR-R128（2026-12-03）

本轮新增 30 件，全部为道莅自研工位 clean-room 原创实现（`origin.mode = original-author`，MIT），
**不含任何上游 OSS 代码**。依据标准：IEEE 754-2019、Modbus 应用协议规范、LEB128(DWARF 7.6)、
微软 FILETIME 定义、GB/T 36276、GB/T 34131、IEC 62933-2、岸边集装箱起重机安全规程与港口作业惯例。
未复制任何源码行；如需引用，请保留本目录 LICENSE 与本节归属说明。

### AUTHOR-R129（2026-12-03）

本轮新增 30 件，全部为道莅自研工位 clean-room 原创实现（`origin.mode = original-author`，MIT），
**不含任何上游 OSS 代码**。依据标准：Modbus Application Protocol V1.1b3、TCP 传输语义、
JJF 1001 通用计量术语、GB 7718 预包装食品标签（20℃ 基准）、巴氏杀菌 PU 定义、CIP 清洗流速准则、
HACCP（CAC/RCP 1-1969 Rev.4）、带式输送机输送量 Q=3.6qv、闭路破碎循环负荷、振动筛筛分效率、
球磨机功率法充填率、圆锥破碎机 CSS-P80 关系。
未复制任何源码行；如需引用，请保留本目录 LICENSE 与本节归属说明。

## AUTHOR-R130（2026-12-04）

本轮新增 31 件，全部为道莅自研工位 clean-room 原创实现（origin.mode = original-author，MIT），
**不含任何上游 OSS 代码**（本班导入探针三仓 0 候选、1 仓下载失败，净增 0）。依据标准：
OPC UA Part 6（1.05）§5.1 编码掩码 / §5.2.2 内建类型二进制编码 / §6.7.2 Chunk 结构、RFC 4122 GUID 布局；
FAO-56 第 3 章 Penman-Monteith ET0 与第 8 章土壤水量平衡、Tetens 饱和水汽压式、DLI=PPFD×光期×0.0036、
湿帘饱和效率 η=(Tdb-Tout)/(Tdb-Twb)；点焊熔核 4√t 判据与 I²t 热输入定标（JIS Z 3140 判据族）、
VDI 2230 扭矩-转角法、白车身 DTS 间隙面差公差带评分、磷化 FA/TA 点数滴定、电泳库仑效率。
未复制任何源码行；如需引用，请保留本目录 LICENSE 与本节归属说明。

## AUTHOR-R131（2026-12-04）

本轮新增 30 件，全部为道莅自研工位 clean-room 原创实现（origin.mode = original-author，MIT）。
依据标准：NMEA 0183 v4.11 语句字段定义（GGA/RMC/VTG/ZDA/GSV/GLL/HDT）、talker ID 分配表、
BIPM 单位换算 1 kn = 1852 m / 3600 s；IMO BWM 公约 D-1/D-2、MARPOL 附录 IV 第 11 条、
SOLAS II-1 舵机与锚机要求、真空蒸馏造水热平衡（潜热 2330 kJ/kg）、机舱通风 Q=P/(ρ·cp·ΔT)；
离散事件仿真固定步长调度、Galois LFSR 伪随机（x^8+x^6+x^5+x^4+1）、多正弦辨识与相位随机化、
码垛交错层排样惯例、IO 通道级故障注入。

同轮导入 fisothemes/TwinCAT-Retentive-Timers（MIT）3 件：FC_DL_RTMFGetCompany、FC_DL_RTMFGetTitle、
FB_DL_RTMFBTimer —— 经去重比对确认均为既有 F_GETCOMPANY / F_GETTITLE / FB_TIMER 同源族副本，
已登记 origin.variant_of 指向首件，**不计净增**；导入件保留上游归属，非自研。
未复制任何源码行；如需引用，请保留本目录 LICENSE 与本节归属说明。

## AUTHOR-R132（2026-12-04）

本轮 30 件全部为**道莅自研 clean-room 原创**（origin.mode=original-author，许可证 MIT），
无外部代码引入、未复制任何源码行。依据的标准与手册已在各文件头「溯源」段逐件标注：

- 纺织 10 件：棉纺手册（环锭纺牵伸效率 95~102%）、GB/T 6097 线密度试验、GB/T 2543.1 捻度测定、
  整经卷绕空心圆柱几何、FZ/T 10007 浆纱上浆率干重法、Pierce 盖覆系数（J. Text. Inst. 1937）、
  GB/T 23976 染色浴比、涤纶热定型 170~200 ℃/20~40 s 工艺窗口。
- 印刷 10 件：ISO 12647-2 网点扩大限值与 Murray-Davies 公式、GB/T 10004 溶剂残留 ≤5 mg/m²、
  胶印/凹印墨膜厚度区间、UV 固化剂量 150~400 mJ/cm²、不干胶模切废边 ≥2 mm、烫金工艺窗口。
- IEC 60870-5-104 10 件：IEC 60870-5-104:2006 第 5.1~5.4 节（APCI/控制域三格式/IOA/序号窗口）、
  IEC 60870-5-4 第 6.8 节 CP56Time2a、IEC 60870-5-101 第 7.2 节（类型标识、传送原因、QDS、DPI、NVA）。

对外口径：本库为「自研 + 导入」混合库，本轮增量全部为自研，不得据此宣称全库自研。

## AUTHOR-R133（2026-12-04 03:00，AUTHOR 班，+30 件，全部自研 clean-room / MIT）

- 造纸纸机 10 件：《制浆造纸手册》二/三/四/五/七册（比能耗、喷速 v=Cd√(2Δp/ρ)、线压与驻留、
  汽水比 1.2~1.5、吹通率 5~15%、运行性三判据）；TAPPI TIP 0404-30/31/38/45/56/58；GB/T 451.3。
- 轮胎橡胶 10 件：《橡胶工业手册》三/四/五/六分册（密炼比能量与热平衡、胎圈、压延辊距-回复、
  口型膨胀与牵引比）；GB/T 1232.1 门尼、GB/T 533 密度、GB/T 9101 H 抽出、GB/T 18505 均匀性、
  GB/T 4501 外缘尺寸、ISO 21940-11 配重。
- 虚拟产线仿真 10 件：《生产系统建模与仿真》节拍/缓冲/阻塞饥饿/看板 N=DT(1+α)/C；VDI 3633；
  SEMI E79 与 Nakajima OEE；Shingo SMED；IEC 60300-3-1（MTBF/MTTR、串联可用率）。

对外口径：本库为「自研 + 导入」混合库，本轮 30 件全部为自研（origin.mode=original-author），
不得据此宣称全库自研。
- AUTHOR-R134（2026-12-04）：新增 30 件，全部为道莅自研 clean-room 原创（origin.mode=original-author，MIT），
  未引入任何上游 OSS 代码；溯源依据为 GB/EN/ISO 标准与 OPC UA 规范（见各件头注 reference 字段）。

## AUTHOR-R136（2026-12-04 · 30 件）

本批次 30 个组件均为**道莅自研 clean-room 实现**，不派生自任何上游仓库代码，许可证 MIT。

- 参考依据（仅引用公开标准与手册的方法与公式，未复制代码）：
  《机械加工工艺手册》《机床设计手册》、GB/T 17421.1、GB/T 6403.4、ISO 4287、ISO 3685；
  《粮食干燥与储运技术》《粮食储藏学》《粮食清理与输送设备》、GB/T 5497、LS/T 1202；
  Modbus Application Protocol V1.1b3、Modbus over Serial Line V1.02。
- 落位：DL_Process 20 件（机床 10 / 粮食 10）、DL_MathData 10 件（Modbus）。
- 说明：本批不含任何 imported-oss 件；全库仍为「自研 + 导入」混合库，对外不得称全部自研。

## NOTICE · AUTHOR-R137（2026-12-04）
- 本批 30 件均为道莅自研工位 clean-room 原创，许可证 MIT，`origin.mode=original-author`，
  未使用任何上游代码，亦未复制任何开源实现。
- 参考依据（仅引用公开标准与手册的方法与公式）：
  IEC 61400-1:2019、IEC 61400-12-1:2017、GB/T 19963.1-2021、DNV-ST-0126、《风力发电机组设计与制造》；
  CiA 301 V4.2.0、CiA 302、ISO 11898-1；DL/T 645-2007、JJG 596。
- 落位：DL_Process 10 件（风电）、DL_MathData 20 件（CANopen 10 / DL-T645 10）。
- 说明：本批无 imported-oss 件；全库仍为「自研 + 导入」混合库，对外不得称全部自研。

## NOTICE · AUTHOR-R139（2026-12-04）
- 本批 30 件均为道莅自研工位 clean-room 原创，许可证 MIT，`origin.mode=original-author`，
  未使用任何上游代码，亦未复制任何开源实现。
- 参考依据（仅引用公开标准与手册的方法与公式）：
  IEC 61850-8-1:2011 / 61850-9-2:2011 / 61850-7-2:2010 / 61850-7-3，ISO/IEC 8825-1:2015（BER）；
  《药品生产质量管理规范》（2010 修订）附录一，USP <905> / <1151>，PDA TR 29，
  EMA/CHMP/CVMP/SWP/169430/2012，Ergun (1952)、Wen & Yu (1966)；
  《铸造手册》第 1/4/5 卷，GB/T 9439、GB/T 1348、GB/T 2684，SAE J442/J443，Chvorinov 模数理论。
- 落位：DL_MathData 10 件（IEC 61850）、DL_Process 20 件（制药 10 / 铸造 10）。
- 说明：本批无 imported-oss 件；全库仍为「自研 + 导入」混合库，对外不得称全部自研。
- 另注：同批次磁盘上存在 8 件未登记的 DNP3 文件，非本班产出、未纳入本批登记与计数。

## AUTHOR-R141（2026-12-04）
本批次 30 件全部为道莅自研（clean-room），非开源导入：
- B4 EtherNet/IP CIP 封装层 ×10 —— 依据 ODVA《EtherNet/IP Adaptation of CIP》Vol1 第 2-4 节、Vol2 第 2-3/2-6 节；
- B7 制药无菌灌装 ×10 —— 依据《中国药典》2020 通则 0102/0904/1421、EU GMP Annex 1(2022)、ISO 14644 系列；
- B8 过程对象仿真 ×10 —— 依据换热/流体/结晶工程手册与集总参数模型，系数需现场标定。
许可证：MIT（原创件，无上游代码）。

## AUTHOR-R143（2026-12-06）
本批次 94 件全部为道莅自研（clean-room），无 imported-oss 件；全库仍为「自研 + 导入」混合库，
对外不得称全部自研。
- 存量补登记 74 件（历史轮次落盘，本班仅补元数据与入册，未改逻辑）：
  DNP3 帧层 ×10 —— IEEE 1815-2012 第 5 章；制药 ×10 —— 《中国药典》2020 通则 + EU GMP Annex 1；
  过程仿真 ×10 —— 集总参数模型与换热/流体手册；光谱 ×10 —— ASTM E1655 / GB/T 29858 多元校正；
  甲醇 ×16 —— 《甲醇工艺学》合成回路与精馏；稀土 ×8 —— 溶剂萃取（P204/P507）串级理论；
  气力输送/制粒 ×14 —— 《气力输送工程》与 GB/T 17812 颗粒耐久性。
- 新作 20 件：B5 ×10 —— ISA-18.2-2016、EEMUA 191、IEC 60812:2018、IEC 61508-4/-6；
  B4 ×10 —— ODVA《CIP Vol 1》第 3-3/3-5/3-6 节与表 5-1.1/5-1.2、ODVA EDS 规范第 4.3/6.3 节。
- 许可证：MIT（原创件，无上游代码）。
- AUTHOR-R144（2026-12-06）：新增 31 件原创件，MIT，无上游代码。
  B4 ×11 —— Modbus 应用协议规范 V1.1b3 第 6.8/6.11/6.12/6.16/6.17/6.21 节与第 7 章异常码表、
  Modbus 串行链路规范 V1.02 第 2.3/2.4 节、Device Identification 对象表；
  B7 ×10 —— GB 50014 第 6.6/6.8/6.9/6.11 节、CJJ 131、GB 18918 表 1、Metcalf & Eddy 第 8 章、
  US EPA UV Disinfection Guidance Manual 第 4 章；
  B8 ×10 —— ADC 量化理论、NAMUR NE 43、IEC 60381-1、IEC 60584-1、IEC 60947-5-1、
  IEC 61508 表 A.6、IEC 61511 共因失效分析。
- AUTHOR-R145（2026-12-06）：新增 40 件原创件，MIT，无上游代码。
  B7 ×30 —— IEC 60904-1/61215/62548、GB/T 19964、IEC 62446-1、IEC 62619/62933-5-2、GB/T 36276；
  GB/T 16461、ISO 8688、Sandvik Coromant 技术手册第 3~5 章、Taylor 刀具寿命方程、ISO 230-3；
  GB/T 4743、GB/T 4669、ISO 2060、《棉纺手册》第 3 版；GB/T 50363、SL 56、FAO-56、
  GB/T 18621、NY/T 1451、GB/T 6970、GB 50072、NRC 奶牛营养需要第 7 版。
  B4 ×10 —— Modbus 应用协议 V1.1b3 第 4.2 节、IEEE 754-2019、RFC 1071、ISO 11898-1/SAE J1939-71、
  Protocol Buffers 编码规范、IEC 61131-3 6.5.2。
- AUTHOR-R146（2026-12-07）：新增 30 件原创件，MIT，无上游代码。
  B5 ×10 —— ISA-18.2-2016 第 9/10/11 章、EEMUA 191、IEC 62682、NAMUR NA 102、IEC 61508-1 表 A.1；
  B7 半导体 ×10 —— SEMI F57/C12/C35/M1、JEDEC JESD22-A114、ANSI/ESD S20.20、SEMI E10、IRDS；
  B7 包装物流 ×10 —— GB/T 6543、GB/T 4857、McKee(1963)、FEFCO、GB/T 18354、GB 1589、VDI 4472/FEM 9.851。

- AUTHOR-R147（2026-12-07）：新增 30 件原创件，MIT，无上游代码。
  B7 橡塑 ×10 —— ISO 294-4、ASTM D955、ISO 1133 / GB/T 3682、注射机厂商手册锁模与注射量标定章节；
  B7 港口散货 ×10 —— GB/T 18435、JTS 165（泊位通过能力）、PIANC 岸电与港口排放报告；
  B4 现场总线帧 ×10 —— IEC 61158 / IEC 61784（Type 12/10/3/16、CPF 8）、ETG.1000、PI 与 CLPA 规范公开字段定义。
  以上均只取公开规范常数与字段位宽，未复制任何第三方实现代码（clean-room）。

- AUTHOR-R148（2026-12-07）：新增 40 件原创件，MIT，无上游代码。
  B7 食品饮料 ×10 —— GB 12693、GB 4789、3-A Sanitary Standards、EHEDG Doc.8/20、ISO 22000/HACCP、
  ICUMSA GS4/3-13、FDA 21 CFR 113、IAPWS-IF97 蒸汽表；
  B7 汽车整车 ×10 —— GB/T 19804、ISO 14373、AWS D8.9M、GB/T 9286、ISO 12944、GB 24409、
  GB/T 16823、VDI 2230、IATF 16949、VDI 2860；
  B7 配电变电 ×10 —— GB 50054、GB 50052、GB/T 15544(IEC 60909)、DL/T 584、GB/T 14549、
  GB/T 12325、IEEE 1584、GB 14048.2、DL/T 604；
  B5 报警治理 ×10 —— ISA-18.2-2016、IEC 62682、EEMUA 191、NAMUR NA 102、GB/T 21109、
  IEC 61508-1 表 A.1、ISO 14224、ISO 55000、MIL-STD-2165。
  以上均只取公开标准条文与常数，未复制任何第三方实现代码（clean-room）。

【AUTHOR-R149（2026-12-07）新增 40 件自研件 · 出处标准】
  B7 造纸 ×10 —— TAPPI TIP 0416、TAPPI T 205/T 411、GB/T 451.2、Valmet/Voith 纸机湿部与压榨操作手册；
  B7 锂电 ×10 —— GB/T 31485、GB/T 31486、极片涂布/辊压/卷绕工艺规范、先导/赢合设备手册；
  B6 机器人上下料 ×10 —— ISO 10218-1/-2、ISO/TS 15066、ISO 9283、VDI 2860、FANUC/ABB 上下料章节；
  B5 报警诊断 ×10 —— ISA-18.2-2016、IEC 62682、EEMUA 191、IEC 61508、ISO 55000。
  以上为道莅自研 clean-room 实现，仅取公开标准条文与常数，未复制任何第三方实现代码。

## AUTHOR-R150（2026-12-07）
本批 40 件全部为 **道莅自研（clean-room）**，不含上游 OSS 代码，许可证 MIT。
依据标准已在每件文件头「溯源 (Origin)」逐件列明：
- 铸造 10 件：GB/T 2684、JB/T 9221、GB/T 5611、ASM Handbook Vol.15、中频炉厂家手册；
- 冷链 10 件：ASHRAE Handbook Refrigeration、GB 50072、IARW 指南、ISO 22005、IEC 60068-2-38；
- 诊断 10 件：ISO 10816-3、ISO 13373-1、ISO 281:2007、ISO 4406、SKF 手册、Randall & Antoni 综述；
- JSON 10 件：RFC 8259、RFC 3629、ECMA-404。
对外表述：本批为自研件，不得称为"全部自研库"的一部分；导入件另见各文件头 origin.mode=imported-oss。

## AUTHOR-R151（2026-12-07）
本批 40 件全部为 **道莅自研（clean-room）**，不含上游 OSS 代码，许可证 MIT。
依据标准已在每件文件头「溯源 (Origin)」逐件列明：
- 水泥 10 件：GB/T 21372、GB 175、GB 16780、JC/T 730、粉磨系统设计手册、HJ 662、JJF 1070；
- 选矿 10 件：选矿学（浮选/磁选/分级）、GB/T 25952、DZ/T 0199、Plitt 经验式、Durand 输送手册、GB 50863；
- 功能安全/报警 10 件：IEC 61508-1/-2/-6、GB/T 20438、IEC 61511-1、ISA-18.2-2016、IEC 62682、EEMUA 191；
- 车辆诊断 10 件：ISO 14229-1、ISO 15765-2、ASAM MCD-1 XCP v1.5、ASAM MCD-1 CCP v2.1、SAE J1979、SAE J2012。
说明：UDS 0x27 种子/密钥件为**结构正确的占位实现**（异或掩码族），真机适配时替换掩码两行，
不声称等价于任何厂商私有算法。对外表述：本批为自研件，不得称为"全部自研库"的一部分。

## AUTHOR-R152（2026-12-07）
本批 40 件全部为 **道莅自研（clean-room）**，不含上游 OSS 代码，许可证 MIT。
依据标准已在每件文件头「溯源 (Origin)」逐件列明：
- 钢铁冶金 10 件：《钢铁冶金学（炼钢部分）》转炉/精炼/连铸章、GB/T 34217、YB/T 4115、Sims 轧制力式、酸洗化学计量；
- 注塑 10 件：《塑料注射成型模具设计手册》、VDI 2544、ISO 294、树脂干燥一阶动力学；
- 日系链路 10 件：OMRON W227 FINS、W342 HostLink、MELSEC MC 3E、Yaskawa MEMOBUS、Siemens S7comm；
- 状态监测 10 件：ISO 13381-1、ASTM D4378、IEEE C57.104、NACE SP0775、API 570、SKF 脂寿命系数、ANSI/ASA S2.75。
说明：杜瓦尔三角为**简化工程判据**（非完整三角多边形插值），件内已注明；对中公差为转速反比折算的
工程近似，不替代厂商对中规范。对外表述：本批为自研件，不得称为"全部自研库"的一部分。

## AUTHOR-R154（2026-12-08）
本批 40 件（R153 落盘、R154 收口）全部为道莅自研（clean-room），不含上游 OSS 代码，许可证 MIT。
依据标准逐件列于文件头「溯源 (Origin)」：
- 陶瓷砖 10 件：GB/T 4100、GB/T 3810 系列、JC/T 465、GB 50546、ISO 13006、建筑陶瓷工艺学；
- 阀门与执行机构 10 件：IEC 60534 系列、ISA-75.01、Namur NE107/NE43、ISO 13849-1、ISO 10816；
- 时间帧与 SNMP 10 件：IEEE 1588-2019、RFC 5905、ISO 8601、ITU-T X.690、RFC 2578、IEEE 1003.1；
- 通信与产线仿真 10 件：IEC 61131-3 仿真模型惯例、IEC 61508-2（诊断覆盖率）、Namur NE43。
说明：PTP/NTP 件只做报文级数值变换，不含任何厂商协议栈源码；仿真件为被控对象近似模型，不声称等价实机特性。
对外表述：本批为自研件，不得称为全部自研库的一部分。
