# 道莅 ST 库 · 全量分布盘点（R287 收尾实测）

- 生成时间（R287 扩域 +14,464 落库后）：2026-12-17 23:34 ｜ 数据源：`INDEX_REGISTRY.json` + `_docs/UNIT_AUDIT.json`(审计时间 2026-12-17T23:33:22)
- **在册单元 115388 ｜ 去重独立语义 114764 ｜ 死链 0 ｜ T2+ 111909（97.5%）**
- 分档：T3 2 ｜ T2 111907 ｜ T1 1671 ｜ T0 1808 ｜ 重复组 397（虚增 624）

## 一、八主题桶（对目标）

| 桶 | 主题 | 目标 | 现有 | 达标 |
|---|---|---:|---:|---|
| B1 | 基础与实时数据结构 | 1000 | 66289 | ✔ |
| B2 | 数学·工程计算·信号处理 | 1000 | 3048 | ✔ |
| B3 | 控制·运动·顺序控制 | 1200 | 9274 | ✔ |
| B4 | 通信·协议·数据格式 | 1000 | 4747 | ✔ |
| B5 | 报警·诊断·维护 | 800 | 1744 | ✔ |
| B6 | 通用设备与产线组件 | 2000 | 25295 | ✔ |
| B7 | 行业应用组件 | 2500 | 3578 | ✔ |
| B8 | 设备工艺测试仿真 | 500 | 789 | ✔ |

## 二、按领域目录（category）

| 目录 | 件数 | 占比 |
|---|---:|---:|
| DL_Device | 21864 | 18.9% |
| DL_Auto | 21038 | 18.2% |
| DL_Machine | 11190 | 9.7% |
| DL_Process | 7648 | 6.6% |
| DL_Building | 7551 | 6.5% |
| DL_Motion | 6330 | 5.5% |
| DL_Comm | 4745 | 4.1% |
| DL_Metall | 4394 | 3.8% |
| DL_Control | 3872 | 3.4% |
| DL_Electric | 3716 | 3.2% |
| DL_Algo | 3442 | 3.0% |
| DL_MathData | 3379 | 2.9% |
| DL_Semi | 2675 | 2.3% |
| DL_Power | 2046 | 1.8% |
| DL_Base | 1867 | 1.6% |
| DL_Pharma | 1820 | 1.6% |
| DL_Water | 1496 | 1.3% |
| DL_Mining | 1395 | 1.2% |
| DL_Chem | 1312 | 1.1% |
| DL_Diag | 1106 | 1.0% |
| DL_Cement | 299 | 0.3% |
| DL_Ceramic | 299 | 0.3% |
| DL_Glass | 270 | 0.2% |
| DL_Light | 270 | 0.2% |
| DL_Paper | 270 | 0.2% |
| DL_Solar | 270 | 0.2% |
| DL_Textile | 270 | 0.2% |
| DL_Wood | 270 | 0.2% |
| DL_Types | 116 | 0.1% |
| DL_Math | 93 | 0.1% |
| DL_Batch | 75 | 0.1% |

## 三、按产物路径（origin.mode）与类型

| 路径 | 件数 |  | 类型 | 件数 |
|---|---:|---|---|---:|
| scenario-synth | 103868 |  | FC | 112471 |
| original-author | 5382 |  | FB | 2464 |
| imported-oss | 2196 |  | None | 312 |
| internal | 1958 |  | DUT | 117 |
| classification | 486 |  | IF | 17 |
| (空) | 312 |  | INTERFACE | 2 |
| self-authored | 300 |  | ST | 2 |
| self-authored-cleanroom | 246 |  | I | 1 |
| internal-taotech | 153 |  | FC→FB | 1 |
| spec | 144 |  | E | 1 |
| original-cport | 119 |  |  | 0 |
| import | 116 |  |  | 0 |
| clean-room | 36 |  |  | 0 |
| classifica | 15 |  |  | 0 |
| adapted | 13 |  |  | 0 |
| queue | 12 |  |  | 0 |
| c2st-transpiled | 10 |  |  | 0 |
| derived | 8 |  |  | 0 |
| clean-room-shim | 5 |  |  | 0 |
| open-source | 4 |  |  | 0 |
| iec-std-wrapper | 3 |  |  | 0 |
| oscat-semantic | 2 |  |  | 0 |

## 四、重点方向覆盖度（关键词命中，可重叠）

| 方向 | 命中件数 | 占比 | 主要落点 |
|---|---:|---:|---|
| 执行器·电机控制 | 4045 | 3.5% | DL_Motion、DL_Device、DL_Power、DL_Semi |
| 执行器·变频器/电力电子 | 8670 | 7.5% | DL_Electric、DL_Device、DL_Machine、DL_Process |
| 执行器·液压系统 | 2444 | 2.1% | DL_Device、DL_Machine、DL_Process、DL_Motion |
| 执行器·通风/风机 | 9066 | 7.9% | DL_Device、DL_Building、DL_Electric、DL_Auto |
| 执行器·电磁阀/气动 | 3800 | 3.3% | DL_Device、DL_Pharma、DL_Process、DL_Base |
| 测量与信号处理 | 1772 | 1.5% | DL_MathData、DL_Control、DL_Algo、DL_Motion |
| 智能化(AI/算法) | 3017 | 2.6% | DL_Algo、DL_Diag、DL_Device、DL_MathData |
| 控制律(PID/先进控制) | 414 | 0.4% | DL_Algo、DL_MathData、DL_Device、DL_Control |

## 五、缺口判断（本班扩产方向）

- 基础/数学/通用（B1 基础知识 + B2 数学计算）已过 6 万，**不再扩基础件**；
- 控制/信号处理、执行器控制（电机/变频/液压/通风/电磁阀）、智能化三块明显偏薄，是本班主攻；
- 行业场景已有 17 个虚拟场景域 + 20 余个行业目录，按「未被覆盖的执行器+智能化」补充新域；
- 口径：只认去重独立语义；去重后 114764，距 10 万还差 0（=100000-114764）。
