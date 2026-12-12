# AUTHOR_LOG — 原创产能班台账

口径：独立语义净增（副本/改名/机械替换不计）。明细见各日 `_Staging_Raw/<日期>/BATTLE_REPORT_AUTHOR_*.md`。

- 2026-12-03 16:0x~17:0x | R122 AUTHOR 班次 | 独立语义 3460->3490（+30）| 3 包：B4 Modbus 数据层 10 / B5 报警优先级与首出 10 / B7 水处理加药与泵站 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 PASS + 独立复核 8/8 + 负向对照 2/2 | 示例抽检 26 PASS / 4 示例缺陷（catalog_gen 数组形参）/ 0 组件缺陷 | 对账 registry 4086 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | tidy 未跑（非导入班）| P0 关闭：st_repo_queue 增 --max-kb 与小仓优先（连修 8 轮）
- 2026-12-03 17:0x~17:4x | R123 AUTHOR 班次 | 独立语义 3490->3520（+30）| 3 包：B4 串行链路成帧 10 / B5 诊断树与报警治理 10 / B7 主题·仓储与分拣执行层 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 PASS + 独立复核 8/8 + 负向对照 2/2 | 示例 30 PASS / 0 组件缺陷 / 0 示例缺陷 | 对账 registry 4116 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 工具修复：catalog_gen 数组形参/IN_OUT 引用/联合编译闸三项 | 遗留：bucket_of 归桶偏差待 R124 修
- 2026-12-03 18:0x~19:0x | R124 AUTHOR 班次 | 独立语义 3520->3550（+30）| 3 包：B4 文本与时间格式 10 / B5 报警生命周期 10 / B7 HVAC 冷冻站与末端 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 PASS + 独立复核 8/8 + 负向对照 2/2 | 示例 30/30 联合编译 PASS | 对账 registry 4146 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 自审修 4 处真缺陷（JsonKeyFind 结尾覆盖 / Hex 0x 前缀不可达 / 横幅抢占条件 / CSV 双段数字）| 新约束：编译器不支持 FOR..DOWNTO
- 2026-12-03 19:0x~19:5x | R125 AUTHOR 班次 | 独立语义 3550->3580（+30）| 3 包：B4 MQTT 报文字节层 10 / B5 维护与可靠性计量 10 / B7 配电与备自投 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 PASS + 独立复核 8/8 + 负向对照 2/2 | 示例联合编译 30/30 PASS | 对账 registry 4176 ≡ counts ≡ 磁盘登记，死链 0，重复组 378 未变 | 自审修 6 处真缺陷（注释符×2/阻抗公式/死条件/误触发/滑窗数学）| 工具：bucket_of 增 mqtt（零回归）
- 2026-12-03 20:0x~20:5x | R126 AUTHOR 班次 | 独立语义 3580->3610（+30）| 3 包：B4 CAN 帧与位域打包 10 / B7 光伏组串与逆变器 10 / B8 传感器与执行器仿真 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 PASS + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30 PASS（工具生成）| 对账 registry 4206 ≡ counts ≡ 磁盘登记，死链 0，重复组 378 未变 | 工具：catalog_gen 改具名实参（形参段重排不再错位）| 新增欠账：FB_DL_PhaseNeutralImbalance 未定义符号等 4 件存量示例缺陷
- 2026-12-03 21:0x~21:3x | R127 AUTHOR 班次 | 独立语义 3610->3640（+30）| 3 包：B7 锂电涂布与卷绕 10 / B7 风电偏航变桨与功率 10 / B5 报警阈值与表决治理 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30（0 示例缺陷 0 组件缺陷）| 对账 registry 4236 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 自审修 4 处真缺陷（头注裸行×3 / 中值算法 / 注释嵌套 / TIME÷REAL）| 归桶：IND_KW 增 lithium，4 件存量件 B6→B7（纠正，非新增）| push 待核
- 2026-12-03 22:0x~22:3x | R128 AUTHOR 班次 | 独立语义 3640->3670（+30）| 3 包：B4 数值表示与二进制编解码 10 / B7 储能簇管理 10 / B7 港口码头作业 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30（0 示例缺陷 0 组件缺陷，均工具生成）| registry 4266 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 自审修 5 处（充电低温/高温原因码、贝序提前完成、半精度刷零标志、落箱余量比较、SHL(x,32) 潜在未定义）| 归桶零位移（未改 unit_audit）| 存量示例抽检 DL_MathData 16/20（4 件既有类缺陷入 QUALITY_DEBT）
- 2026-12-03 23:0x~23:3x | R129 AUTHOR 班次 | 独立语义 3670->3700（+30）| 3 包：B8 通信对端与故障注入 10 / B7 食品饮料灌装与无菌 10 / B7 矿山输送破碎 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 10/10 + 负向对照 3/3 | 示例联合编译 30/30（工具生成）| registry 4296 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B7+20 B8+10，零位移 | 自审修 6 处（噪声有符号映射 / 假饱和 / 在途停用仍应答 / 重试计数与在线初值 / dup 残留 / 恒等分支）
- 2026-12-04 00:0x~00:5x | R130 AUTHOR 班次 | 独立语义 3700->3731（+31）| 3 包：B4 OPC UA 二进制编码 11 / B7 农业温室与水肥灌溉 10 / B7 汽车焊装与总装 10 | 全 clean-room（original-author, MIT）| 闸门 31/31 + 独立复核 11/11 + 负向对照 3/3 | 示例联合编译 31/31 | registry 4327 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+11 B7+20，零位移 | 自审修 6 处真缺陷（NodeId 头长/ET0 273.3/湿帘级数/GDD 截断口径/熔核厚板/滑橇单向误锁）| 班型：IMPORT 三仓探针全零转 AUTHOR
- 2026-12-04 01:0x~02:0x | R131 AUTHOR 班次 | 独立语义 3731->3761（+30）| 3 包：B4 NMEA 语句解析 10 / B7 船舶机舱 10 / B8 仿真激励与虚拟产线 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30 | registry 4360 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+10 B8+10，零位移 | 自审修 6 处（度分除数/多正弦时间基准/码垛满层越界/压载水死分支/分油机除零/污水净流量）| 导入 3 件全为副本（variant_of），净增 0 | _CATALOG、_TESTS 移出版本控制
- 2026-12-04 02:0x~02:4x | R132 AUTHOR 班次 | 独立语义 3761->3791（+30）| 3 包：B7 纺织 10 / B7 印刷 10 / B4 IEC 60870-5-104 ASDU 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30（工具生成）| registry 4390 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+20，零位移 | 自审修 5 处（经轴体积当层厚/类型标识 33~35 串档/回温未清升温计时/停止与启动并存/REAL 入参 n 前缀）| 新教训：文件名须与 POU 名一致（2 件补 Calc 后缀）
- 2026-12-04 03:0x~03:5x | R133 AUTHOR 班次 | 独立语义 3791->3821（+30）| 3 包：B7 造纸纸机 10 / B7 轮胎橡胶 10 / B8 虚拟产线节拍仿真 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 8/8 + 负向对照 3/3 | 示例联合编译 30/30（catalog_gen 生成）| registry 4390->4420 ≡ counts ≡ 登记路径，死链 0，重复组 378 未变 | 桶增量 B7+20 B8+10；唯一口径变更 IND_KW 增 paper/造纸（2 件存量 B6→B7 位移，总数不变）| 自审修 4 处（节拍模型占位假节拍→改 tNow 入参并用 n−1 间隔/瓶颈 argmax 改为剔除自身求次大/饥饱 FB 用上一周期残留位判态/胎圈件重复有限性条件）| 班型：四仓探针全非 ST（C++/C#/Rust）连续 4 班导入净增 0 转 AUTHOR
- 2026-12-04 04:0x | R134 AUTHOR 班次 | 独立语义 3821->3851（+30）| 3 包：B7 玻璃深加工 10 / B7 水泥窑 10 / B4 OPC UA 二进制报文层 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向对照 3/3 | 示例联合编译 30/30（catalog_gen 生成）| registry 4420->4450 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+25(B6-5)，口径变更 IND_KW 增 glass/玻璃/cement/水泥 致 5 件存量 B6→B7 | 自审修 3 处（发布通知固定开销漏 4 字节 / 篦冷机 Nm3/s 误名 KgS / 烟气折算方向描述错） ｜ PUSH 部分成功：串行 200 件/批已提交（remote head d504ff8），大批量 401 未完成，本班 30 件待下轮续传
- 2026-12-04 05:0x~05:1x | R135 AUTHOR 班次 | 独立语义 3851->3881（+30）| 3 包：B7 造纸涂布与整饰 10 / B7 光伏电池片湿法与镀膜 10 / B7 锂电电芯装配 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向对照 3/3 | 示例联合编译 30/30（catalog_gen 生成）| registry 4450->4480 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B7+30，零位移（未改 unit_audit，光伏靠 tags 归桶）| 自审写死 5 条（量纲先行不补/1000，双面单面必须显式，m/min×60 时间因子，边缘带按窗宽比例，tags 须显式写光伏）| 班型：三仓探针均非 ST（配置/dotfiles/0 候选），连续 6 班导入净增 0 转 AUTHOR
- 2026-12-04 06:0x~06:2x | R136 AUTHOR 班次 | 独立语义 3881->3911（+30）| 3 包：B7 机床磨削与精度 10 / B7 农业粮食烘干与清理 10 / B4 Modbus 报文时序与扩展功能码 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向对照 3/3（E007/E048/E052）| 示例联合编译 30/30（catalog_gen 生成）| registry 4480->4510 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+20，零位移（未改 unit_audit：机床/农业用既有标签，Modbus 用名称词）| 自审修 8 处（圆度把偏心当圆度、斗提轴功率除数 3.6→3600、通风阻力系数 900→20000、比风量阈值→3000、切削力示例期望值、0x14 短帧余数盲区、线圈单字节末掩码、质量流量措辞）| 班型：四仓探针全非 ST 码，连续 7 班导入净增 0 转 AUTHOR
- 2026-12-04 07:0x~07:4x | R137 AUTHOR 班次 | 独立语义 3911->3941（+30）| 3 包：B7 风电机组与场站 10 / B4 CANopen 帧层 10 / B4 DL-T645 电表规约 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向对照 3/3（E007/E048/E052）| 示例联合编译 30/30（catalog_gen 生成）| registry 4510->4540 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+20 B7+10，零位移（未改 unit_audit）| 撞库撤件 4（WindDensityCorrectedPower·AirDensity·PitchRateLimit·YawMisalignLoss 与既有同义），另补 4 件 | 自审写死 5 条（结冰风速因子阶跃、油温忽略风阻项、SYNC 周期 INT 上限未声明、费率容差放宽、645 校验和外部传入）| 班型：连续 8 班导入净增 0（队列 145 仓均为非 ST 或需整体移植），按 IMPORT 班第 6 条转 AUTHOR
- 2026-12-04 08:2x~09:2x | R138 AUTHOR 班次 | 独立语义 3941->3971（+30）| 3 包：B4 J1939 车载网络 10 / B4 BACnet MS-TP 与 IP 10 / B5 报警诊断结构空白 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向对照 3/3（E006/E048/E037）| 示例联合编译 30/30（catalog_gen 生成）| registry 4540->4570 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+20 B5+10，零位移 | 撞库撤件 3（AlarmSlaTimer≈AlarmAckTimeoutEscalate / AlarmEventRingLog≈AlarmSoeRecorder / AlarmDowntimePareto≈MaintFailurePareto），另补 3 件（反事实定位/同码复现/共现关联度）| 自审修 5 处（SPN 逐位累乘 2 致位序镜像 / ECU 实例取错字节 / 交接空位不可复用 / 闭包自反位用全局标志 / 复现监控负天数）| 口径变更：unit_audit 归桶词补 j1939/mstp/bacnet/apdu/bvlc，全库零位移 | 班型：连续 8 班导入净增 0，按 IMPORT 班第 6 条转 AUTHOR

- 2026-12-04 09:2x~10:1x | R139 AUTHOR 班次 | 独立语义 3971->4001（+30）| 3 包：B4 IEC 61850 报文层 10 / B7 制药口服固体制剂 10 / B7 铸造熔炼与造型 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向 3/3（E007/E048/E004）| 示例联合编译 30/30（catalog_gen 生成 783+1049 份）| registry 4570->4600 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+30(B6-10 口径修正位移)，总数不变 | 撞库撤件 5（DNP3 四件让位并行会话 / 砂铁比重复）+ 未落笔 1（紧实率同名已登记）| 自审修 5 处（MMS Initiate 长度与 nGap / invokeID 未升 2 字节 / 除尘自证判据 / 滚压比魔数 0.01 / 干燥保持用常量 TRUE）| 异常：09:24 另有会话写入 8 件未登记 DNP3，本班不碰不计并披露

- 2026-12-04 10:0x~10:3x | R140 AUTHOR 班次 | 独立语义 4001->4031（+30）| 3 包：B4 Modbus-TCP MBAP 事务层 10 / B7 矿山井下通风排水 10 / B7 半导体后道封测 10 | 全 clean-room（original-author, MIT）| 闸门 30/30 + 独立复核 30/30 + 负向 3/3（E007/E048/E004）| 示例联合编译 30/30 | registry 4600->4630 ≡ counts ≡ 磁盘，死链 0，重复组 378 未变 | 桶增量 B4+10 B7+20（另 5 件存量 B6→B7 口径位移，总数不变）| 自审修 3 处（翘曲系数 4 倍偏差 / 需风量密度修正方向 / 键合线长文案与算例矛盾）| 班型：连续 9 班导入净增 0，按 IMPORT 班第 6 条转 AUTHOR

## R141 · 2026-12-04 11:05~12:50 · AUTHOR 班 · +30
- 三包：B4 EtherNet/IP CIP 封装层 10（DL_MathData，原 0 件）｜B7 制药无菌灌装 10｜B8 过程对象仿真 10（均 DL_Process）
- 独立语义 4,031→4,061；T2 2,156→2,186；死链 0；重复组 378 未变；registry 4,660
- 闸门 30/30、逆序捆绑复核 30/30、负向 3/3、示例联合 20/20
- 口径变更：unit_audit B4 关键词增 enip/ethernet-ip/ethernetip（位移 0 件）
- 自审 5 处修正（详见 QUALITY_DEBT 第十一节与战报第四节）

## AUTHOR-R142 · 2026-12-04 12:00~12:2x（AUTHOR 班）
- 独立语义 4,061 → 4,091（+30）；registry 4,690；T2 2,216；死链 0；重复组 378 未变
- 包：B4 EtherNet/IP CIP 服务层 10（DL_MathData）｜B8 测试判定与激励调度 10（DL_Device）｜B7 生物制药上游 10（DL_Process）
- 闸门 30/30（逐件独进程）、负向 3/3（E006/E007/E048/E031）、示例联合 30/30、按包整组联合 3/3、撞库 0
- 归桶零位移：未改 unit_audit 关键词（B4 enip / B7 pharma / B8 simulation 标签）
- 自审 6 处真缺陷已改（补位误判、回差方向、收集池门限自证、步骤时长偏短、两处示例算错）
- 收尾：CHANGELOG v3.22.0；NOTICE AUTHOR-R142；QUALITY_DEBT 第十二节（本班欠账 0）

## R143（2026-12-06 20:05~，AUTHOR 班 · 中断续跑）
- 班型：字面 IMPORT（当日 0 班、队列 145 未收割）但连续 12 班导入净增 0 → 转 AUTHOR；T0 24.4% 未触 MAINTAIN。
- 产出 +94（4,091→4,185）：存量抢救 74（散件 1,000 件闸门 PASS 84，剔除机械/同族 10）+ 新作 20（B5 10 / B4 10）。
- 质量：逐件闸门 94/94；逆序复核 8/8；负向 3/3（E048/E006+E007/E031）；编目示例 20/20 生成并联合编译通过；撞库 0。
- 自审 3 处真缺陷已改（KPI 陈旧重复计数 / 覆盖率延迟丢 0 样本 / Identity 状态位越权断言）。
- 散件池判定：916 件不可修复（声明段丢失 / 测试脚手架 / TwinCAT 专有），已停止挂账。
- 收尾：CHANGELOG v3.24.0；NOTICE AUTHOR-R143；QUALITY_DEBT 第十三节（本班欠账 0）。

## AUTHOR-R144（2026-12-06 20:30~21:2x）｜ +31 独立语义
- 班型：字面 IMPORT（当日 0 班、队列 145）但连续 13 班导入净增 0 → 转 AUTHOR；T0 27.4% 未触 MAINTAIN。
- 产出 4,185 → 4,216：B4 Modbus 诊断与设备识别 11｜B7 污水工艺 10｜B8 非理想性仿真 10。
- 质量：逐件 31/31 PASS；逆序复核 8/8；负向 3/3（E048/E006+E007/E031）；编目示例 31/31 且联合编译 31/31；撞库 0；档位 31/31 T2。
- 自审 2 处真缺陷已改（DevId 缓冲越界钳位 / 指纹负取模）。
- 收尾：CHANGELOG v3.25.0；NOTICE AUTHOR-R144；QUALITY_DEBT 第十四节（本班欠账 0）。

## AUTHOR-R145（2026-12-06 23:42~次日 00:5x）｜ +40 独立语义
- 班型：字面 IMPORT（当日 0 班、队列 145）但连续 13 班导入净增 0 → AUTHOR；T0 26.9% 未触 MAINTAIN。
- 产出 4,216 → 4,256：B7 光伏储能 10｜B7 机床纺织 10｜B7 设施农业 10｜B4 通信编解码 10。
- 质量：逐件 40/40 PASS；逆序复核 9/9；负向 3/3；编目示例 40/40 且联合编译 40/40；撞库 0；档位 40/40 T2。
- 自审 4 处真缺陷已改（泰勒 n=0.125 开方链 / CAN 长度溢出 / BADC 与 CDAB 同式 / 寄存器跨度 INT 溢出）。
- 收尾：CHANGELOG v3.26.0；NOTICE AUTHOR-R145；QUALITY_DEBT 第十五节（本班欠账 0）。

## AUTHOR-R146（2026-12-07 07:06~08:0x）｜ +30 独立语义
- 起因：自动化被整体 PAUSED，整夜无班次；已恢复 ACTIVE（每小时）。
- 产出 4,256 → 4,286：B5 报警治理 10｜B7 半导体封测 10｜B7 包装物流 10。
- 质量：逐件 30/30 PASS；逆序复核 8/8；负向 3/3（E048/E006+E007/E031）；编目示例 30/30 且联合编译 30/30；撞库 0；档位 30/30 T2。
- 自审 3 处真缺陷：热板 bOk 语义重载 / UPW 超限仍判合格 / 工况窗口未钳 nHoldCyc。
- 命名事故：aT 撞 ST 保留字 AT → 数组温度统一 aTemp。

## AUTHOR-R147（2026-12-07 09:11~09:3x）｜ +30 独立语义
- 班型：字面 IMPORT（队列 89 仓未收割）但连续 14 班导入净增 0 → 转 AUTHOR；T0 26.7% 未触 MAINTAIN。
- 产出 4,286 → 4,316：B7 橡塑注塑 10｜B7 港口散货 10｜B4 现场总线帧 10（EtherCAT/PROFINET/DP/Sercos/CC-Link 首覆盖）。
- 质量：逐件 30/30 PASS；逆序复核 8/8；负向 3/3（E048 / E006+E007 / E037 而非旧记的 E031）；
  编目示例 30/30 且联合编译 30/30；撞名撞键 0；档位 30/30 T2。
- 自审 2 真缺陷：A7 示例 1.03→1.64（Arrhenius 符号）｜B8 潮窗 6.5→3.36 h。
- 工具缺陷：VAR CONSTANT 丢初值（0.85→0），修 emit 后整包重生成。
- 事故：rm -f DL_Process/FC_DL_Port*.st 误删 2 件在册件，git checkout 恢复，死链回 0。登记目录禁用通配删除。

## R148（2026-12-07 10:05~11:2x，AUTHOR 班，+40）
- 班型：字面 IMPORT（队列 89）但连续 14 班导入净增 0 → AUTHOR；T0 26.3% 未触 MAINTAIN。按 R148 P0 上到 40 件/班、4 包。
- 产出 4,316 → 4,356：B7 食品饮料 10｜B7 汽车整车 10｜B7 配电变电 10｜B5 报警治理 10（全新增，零副本）。
- 质量：逐件 40/40 PASS；编目后复核 40/40；逆序数值回代 8 组一致；负向 3/3（E048 / E037 / E004）；
  编目示例 40/40 且联合编译 40/40；撞名撞键 0；档位 40/40 T2。
- 自审 3 真缺陷：CO2 亨利常数 Arrhenius 符号反（低温反而溶解度降）｜无功补偿动作后 Q 用减号致切除后 Q 反增｜
  维护窗口环形重叠只展开一侧致跨零点漏判。
- 坑：SHR() 只收位类型（INT 报 E062），整数除 2 替代；FB 内 RETURN 前须赋齐 VAR_OUTPUT。
- 工具：_r148_lib / p1..p4 / pre / gate / case / reg / verify / fix1 / fix2。

## R149（2026-12-07 11:09~11:30，AUTHOR 班，+40）
- 班型：字面 IMPORT（当日 0 班、队列 89 仓）但连续 14 班导入净增 0 → AUTHOR；T0 23.0% 未触 MAINTAIN。
- 产出 4,356 → 4,396：B7 造纸 10｜B7 锂电 10｜B6 机器人上下料 10｜B5 报警诊断 10（全新增）。
- 去重收口：初版"优先级仲裁/确认锁存"与既有 FB_DL_AlarmPriorityArbiter / FB_DL_AlarmAckLatch 撞键，
  当班撤除换入 事件环形槽位、维护窗口跨零点重叠 2 件；净增仍 +40。
- 质量：逐件 40/40 PASS；告警 0（E067/E165 零出现）；负向对照 E052/E048 rc=1；数值回代 12 组一致；
  负向域闸 3/3；示例联合编译 40/40；撞名撞键 0；死链 0；档位 40/40 T2。
- 自审 3 处：维护窗口重叠 k=+24 算成 6h（应 3h，未取 max 左端）｜登记溯源/标签错位（名字切片颠倒，
  误伤 69 件历史元数据已回滚）｜IND_KW 的 "wind" 子串命中 forceWindow 致 B6 件误归 B7（改名 GripForceRange）。
- 口径坑：unit_audit 的 file_path 是相对路径，必须在 C:\Library 下运行，否则假报 836 死链。
- 工具：_r149_pre / b5 / b5b / dup2 / reg / fix / fix2 / fix3 / num / case / case2 / warn / recon2。
- 2026-12-07 12:3x AUTHOR-R150：+40（4,396→4,436）| B7+20(铸造10/冷链10) B5+10(旋转机械诊断) B4+10(JSON子集) | 闸门40/40 逆序8/8 负向3/3 示例40/40 回代40/40 | 死链0 撞库0 全T2 | 自审4处（测漏年化/保温厚度/RUL预警/解码字节）
- 2026-12-07 13:0x AUTHOR-R151：+40（4,436→4,476）| B7+20(水泥粉磨余热10/选矿工艺10) B5+10(功能安全+报警治理) B4+10(UDS/XCP/CCP/OBD) | 闸门40/40 示例联编40/40 负向3/3 | 死链0 撞库0 全T2 | 自审3处（SLA权重/因果链阈值/1oo1共因）
- 2026-12-07 14:1x AUTHOR-R152：+40（4,476→4,516）| B7+20(钢铁冶金10/注塑10) B5+10(状态监测诊断) B4+10(FINS/MC/HostLink/MEMOBUS/S7comm) | 闸门40/40 负向3/3(E048/E007/E059) 编目40/40 示例联编40/40 数值回代55/55 | 死链0 撞库0 全T2 | 自审4处（冻结时间1.02→0.81/归桶三踩空/并行撞名/关键词缺钢铁）
- 2026-12-08 03:0x AUTHOR-R154：+40（4,516→4,556）| 收口 R153 中断件（陶瓷10/阀门诊断10/时间帧+SNMP10/通信与产线仿真10） | 闸门40/40 示例联编40/40 负向4/4(E048/E052/E037/E059) 全T2 | 死链0 撞库0 | 自曝：玻璃草稿10件与既有15件重叠全撤 / 查重方法错 / 闸门盲区 INT→BOOL 与常量越界
- 2026-12-08 06:1x AUTHOR-R155（v3 双包）：+41（4,556→4,597）| B7+20(配电与变电所 三批:热路/调压无功/短路弧闪/接地计量/备自投需量) B5+21(故障证据/间歇锁存/安全仪表统计/维护资源) | 闸门41/41 换序8/8 负向3/3(E048/E007/E059) 编目41/41 示例派生41/41 | 死链0 撞库0 全T2 | 未做：T3测试执行(欠账41)、IMPORT线(按令停) | 已知偏差：B5件编目落 _CATALOG/B6
- 2026-12-08 08:2x AUTHOR-R156：+30（4,597→4,627）| B7+20(橡塑挤出10/港口集装箱码头10) B4+10(SunSpec Modbus 7 + OCPP 3) | 闸门30/30 换序8/8 带示例联编8/8 负向3/3(E048/E007/E059) 全T2 | 死链0 撞库0 | 自曝：港口3件与既有13件语义重叠直接撤稿、归桶两次误判(udp/model关键词)改名回桶、SHR泛型E062一处修正 | 未做：40件目标只完成30、T3测试、IMPORT线 | 护栏位置参数与--target不一致
- 2026-12-08 08:1x AUTHOR-R157（v3 双包 40）：+40（4,627→4,667）| B7+20(立体库AS/RS设备层10/机床换刀与辅助设备层10) B4+20(HART 7 / PROFIBUS DP 6 / CJ-T188 5 / BACnet 2) | 闸门40/40 换序8/8 示例回填联编40/40 负向3/3(E048/E007/E059) 全T2 | 死链0 撞名0（撤稿7处：水处理整包+立体库2题与R82/R122/R144/R155重叠）| 自曝：Cjt188HeatFrameBcd 返回类型 INT→REAL 修正（E067/E163）| 未做：T3运行测试、IMPORT线(按令停) | 护栏须用 --target 40 而非位置参数
- 2026-12-08 08:4x IMPORT-v2：+143（4,627→4,810）| 导入 SRCI 76 + aixocat 67 | 闸门 143/143 独立复闸 PASS | 撤 6 件不合格 | 引擎 oss_batch+_import_run 上线，闭包 18%→61% | 补 StrReplace 等 shim | 全 T1 欠账 QUALITY_DEBT.md
2026-12-08 R158 MIXED：+22（自研 22 / 导入 0），4,810→4,832。B7+10 矿山（跑偏/顶板/炮烟/自燃/瓦斯/局扇/张力/硐室/分风/降尘），B4+12（M-Bus/KNX/POWERLINK 帧层）。闸门 22/22 PASS，换序 8/8，负向 3/3。撤稿 4 件撞车（主扇工况/水仓轮值/突水/通风阻力）。E062 DINT 位运算坑复现，除法取模修复。A 段 accepted=7 未入库，登记链断。
2026-12-08 R159 MIXED：+36（导入 6 / 自研 30），4,832→4,868。B7+20（船舶 10：绞车收放索长/船体应变峰值/轴功率/滑失比/升沉补偿/板缝温度间隙/水尺计重/燃油粘度-温度/GM+FSC/舱盖四条件联锁；半导体 10：炉温区极差/Deal-Grove 氧化/MFC 配比/舟载片位/拉晶速率/熔硅液位/氩气吹扫/坩埚余量/硅片 bow/CMP Preston），B4+10（EtherCAT ESM/DC/SM/CoE 4、PROFINET DCP/IOPS 2、CoAP 选项/Observe 2、LoRaWAN JoinAccept 1、EnDat 帧宽 1）。闸门 30/30 PASS，换序 8/8，示例联编 8/8，负向 3/3（E048/E006+E007/E052）。**修掉导入净增恒 0 根因**：oss_batch 登记前复闸未带依赖闭包 → 闭包件全判死 → registry 不写；改为 files_of() 带依赖一起编后，accepted 6 全部入库。撞名 0（bucket_of 预演 30/30 + 全名/norm_key/子串 25 词三查）。

- R160 12:0x–13:0x MIXED ｜ +13（导入 1 / 自研 12）｜ 4,868→4,881 ｜ registry 5,480 ｜ 死链 0 ｜ 全 T2（T3 待执行）｜ B7+12 B6+1 ｜ 撤稿 8（造纸锂电饱和）｜ 修 DUT 内联 E007 回归 + 1,027 条相对路径归一化 ｜ A段 426→1（E052 接口不可移植为主因）
R161 | 2026-12-08 13:58 | AUTHOR+MIXED | +45 (导入 0 / 自研 45) | B4+15 B5+15 B7+15 | 闸门 45/45 PASS | 换序 8/8 | 负向 E006+E007/E048/E032 | registry 5525 死链 0 | 战报 BATTLE_REPORT_MIXED_1358.md
R162 | 2026-12-08 14:25 | MIXED | +48 (导入 0 / 自研 48) | B4+16 B5+16 B7+16 | 闸门 48/48 PASS | 换序 24/24 | 负向 E006+E007/E048/E067+E163 | registry 5573 死链 0 | A段 425 cand accepted=0（池耗尽） | 战报 BATTLE_REPORT_MIXED_1425.md
R163 | 2026-12-08 15:10 | MIXED(v4) | +48 (导入 0 / 自研 48) | B4+16 B5+16 B7+16 | 闸门 48/48 PASS | 换序 8/8 | 负向 E048/E006+E007/E062+E037/E032 | registry 5621 死链 0 | A段 20仓425cand accepted=0（86仓池可移植件枯竭，OOP约740件） | 修 E067（HSR序号INT→DINT） | 战报 BATTLE_REPORT_MIXED_1510.md
R164 | 2026-12-08 23:55 | MIXED(v4) | +20 (导入 0 / 自研 20) | B7+20 | 闸门 20/20 PASS | 换序 8/8 一致 | 负向 4/4 拒（E048/E006+E007/E037/E052） | registry 5641 死链 0 独立语义 5042 | A段 20仓425cand accepted=0（根因已定位：TwinCAT 厂商命名空间类型缺失 E052/E048 占315、INTERNAL 保留字 E138 占32；剥离 INTERNAL 探针仅回收6件，未改管线） | 修 2 处自身缺陷：切筋成形超时锁存步位、TON 内联 T#100MS 与 T#10MIN（该闸不认 MIN 单位） | 修正 counts 字段历史漂移（DL_Algo 388→435、DL_Comm 22→69，非本班造成） | 战报 BATTLE_REPORT_MIXED_2355.md
R165 | 2026-12-09 00:20 | FIX(管线修复) | +9 (导入 9 / 自研 0) | B1+1 B2+2 B4+6 | 闸门逐件 PASS | registry 5650 死链 0 独立语义 5051 | 修 4 处真缺陷：①stub 厂商类型层(2357→2966行，Tc2_MC2/T_MaxString/Tc2_Utilities/Tc2_Math) ②ANY* 是 RuSTy 内建泛型不可 TYPE 重声明(首版误声明 15 条致 E004 Ambiguous，已删) ③OOP 由「见到即丢」改剥离重试(源仓1982件可救468件，候选425→841) ④闭包 rmap 大小写不一致致救援100%失效(rmap_up 对齐4处) | 附带修正 INTERNAL 修饰符位置(上游写在关键字之后) | 实测 plc --check 仅 0.22s，编译非瓶颈 | 60-80/轮未达标：卡点是池子见底非管线能力(队列含 .config/iOSCategories 等非ST仓，OSCAT 仓实为 Java 工程) | 战报 BATTLE_REPORT_FIX_0020.md
R167 | 2026-12-09 09:20 | MIXED(v4) | +40 (导入 0 / 自研 40) | B4+12 B5+8 B7+20 | 闸门 40/40 PASS | 换序 8/8 一致 | 负向 4/4 拒（E048/E006+E007/E052/E062+E037） | registry 6249 死链 0 独立语义 5641 T2 3094 | A段 82仓 635cand accepted=0（去重后池子采尽，R166 已收割完可移植件；8仓 0.4s 为 GPL 许可证拦截） | 新工具 _r167_pre.py 域覆盖扫描器（扫 name+tags 150 个候选域词，只在 0 命中域开题）——本班 40 件全部落在零覆盖域：铜冶炼/高炉/氯碱/聚烯烃/制糖/海水淡化/镍/钛白 + SparkplugB/802.1Qbv/ISO15765/AMQP/LwM2M/TR-069/Zigbee/Thread/NB-IoT/LTE-M + 变压器PI/GIS-SF6/压缩机阀片/叉车电池/扶梯梯级链/吊钩疲劳/母排温升/电梯曳引绳 | 修 2 处生成器缺陷：①数组参数须写 ARRAY[0..N] OF BYTE，裸 BYTE 报 E059 ②FOR 下标未声明 → E048 | _r167_w.py pref 自动推导 pin/pout，生成器代码量较 R164 降约 55% | _r167_neg.py 负向只看编译器出码，修正体积条件误判 | 战报 BATTLE_REPORT_MIXED_0920.md
R167-FIX | 2026-12-09 09:5x | 收工复核 | 净增 +0（仅更正口径） | 查明 63 件已随 07:57 窄窗口跑入库（registry 07 时段 64 件 round=IMPORT-v2），未丢失；死链 0 | 归因更正：09:02 全量跑 accepted=0 的真因是**去重命中**（同批件刚被 07:57 并发跑登记），非战报原写的"料源枯竭" | 结论仍成立：加锁后串行复验 20-200 窗口 cand=103/acc=0、1-19 窗口 cand=3/acc=0，该批仓确已收割干净 | 根因已修：_import_run.py 加 .import.lock 独占锁（TTL 70min 防死锁），实测可拒并发 --apply；此后同一时间只允许一个 --apply 实例，扫不同 min-st/max-st 窗口必须串行 | 顺带：卡 1h02m 的 _r166_probe_repos.py 已停（GitHub 未认证配额 60/h 耗尽后空转，_r166_repos_probed.json 未落盘），新仓探测需 token 或降频 ≤50 仓/h | 战报已加「收工后复核」节；飞书群已发更正（om_x100b7ebe815f6c80b0791699cdc5cf4）
R168 | 2026-12-09 09:2x | 料源扩充 | +1（Beckhoff TF5500，0BSD） | registry 6249→6250 死链 0 | 下载 5 仓到 _oss_cache：eclipse-oscat 归档 807 ST（BASIC 602/NETWORK 148/BUILDING 57）、PLC-lang 2 ST、Beckhoff TF5500 37 ST；CONTROLLINO 与 mn-automation 实为 0 ST 已删 | 通道：codeload 可用(200)，api.github.com 已限流(403)，走 codeload ZIP 免 token | **许可证定性更正**：OSCAT 非 GPL-3.0，eclipse 归档自有协议 1.2 条「免费可商用、允许再分发，须免费+署名 WWW.OSCAT.DE」，无传染性；_import_run.py 原硬编码 GPL-3.0 属误判 | Beckhoff TF5500 = 0BSD（等同 CC0）白名单内，已导入 +1（37 ST 多为 .tcpou 依赖 MC3 厂商库，仅 1 件可移植） | OSCAT 干跑测算：801 POU → cand 111 → accepted 39，dup 529（库内已有 499 件 OSCAT 系：brOscatLib 391 + 接口参考 56 + clean-room 39），**真实净增上限仅 39** | 待决策：OSCAT 走 A(白名单放行+署名)/B(clean-room 重写)/C(不导入)；推荐 A | 未获取：Siemens LGF、DMC Open Library（需登录/登记） | 扩展名坑：OSCAT 为大写 .ST，采集器只认小写，已批量改小写 807 个 | 战报 SOURCING_R168.md
R169-CLIBS | 2026-12-09 09:5x | C标准库对照300件 | +300（自研300/导入0） | registry 6250→6550 独立语义 5642→5942 死链 0 全T2 | 桶 B1+120 B2+95 B3+25 B4+60 | 闸门 300/300 PASS 换序 24/24 负向 4/4（E048/E006/E037/E032）撞名 0 | 新工具 _r169_w/g1-g5/g4fix/gate/verify/register | **平台限制（实测）**：RuSTy 无 CHAR_TO_BYTE/BYTE_TO_CHAR/CHAR_TO_INT，MID() 返回 STRING 不可取字节码 → 字符判定改字面量比较、数字解析改 DINT_TO_STRING 反向匹配；STRING(255) 告警 E014 统一改 STRING[255] | **语义降级8件已标注**：位模式互转6件(110-115)为数值转换非IEEE754位重解释（ST无联合体指针）；BytesToHexStr 输出十进制半字节、HexStrToBytes 仅收十进制数字 | 全部件自足化（逐件单编闸下跨件调用必E048） | **负向判据修正**：首轮3/4被<400B体积条件假拒，改只看编译器出码；实测 DWORD→BYTE 隐式转换与数组下标用变量 均 rc=0 不可作负向 | 欠账：300件T3待执行、未登记989件、重名10条 | 战报 BATTLE_REPORT_R169_CLIBS.md 飞书已发
R170-PLCFIELD | 2026-12-09 10:0x | 工控PLC现场240条清单 | +154（自研154/导入0） | registry 6550→6704 独立语义 5942→6096 死链 0 全T2 | 桶 B3+51 B2+34 B4+31 B5+29 B1+7 B6+2 | 闸门 154/154 换序 24/24 负向 4/4（E048/E006/E037/E048）撞名 0 登记前复闸 154/154 | **清单240条中86条已在库内**：逐条核签后复用——84条签名一致（15条仅VAR_INPUT/VAR_IN_OUT声明先后不同，ST语义等价），2条仅参数名不同（FC_AbsDint 库内iVal/清单diVal；FC_AbsLreal 库内rVal/清单lrVal）；按铁律未覆盖既有件、未改名蒙混 | **技术突破：IEEE754真位模式推翻R169降级结论**——实测 RuSTy 不支持 UNION（E007/E006）但算术法位模式编解码可行：解码拆符号/阶码/尾数+整数次幂循环累乘，编码规格化到[1,2)取ROUND((norm-1)*2^23)+尾数进位阶码加1+指数越界输出全0返回FALSE；本轮10件IEEE754件为真位模式而非数值转换 | **平台限制（实测）**：VAR_OUT 不支持(E007)→统一写同义词VAR_OUTPUT（含数组型输出可用）；SHL/SHR 不接UDINT(E062非ANY_BIT)→故障码3件走DWORD中转；WORD_TO_INT 裸名赋值被解析为变量(E037)→加DINT_TO_INT(DWORD_TO_DINT())中转；UNION 不支持→算术法 | 设计：状态件全部要求调用方自持上周期状态(VAR_IN_OUT显式传入+件内回写)；队列满/空拒绝操作返回FALSE不静默丢数据；互锁数量越界/参数上下限颠倒取安全侧判非法；急停复位要求回路先恢复闭合；计数封顶防翻转 | 新工具 _r170_names/_r170_sigcheck(已存在件签名比对器)/_r170_w/_r170_g1,g2a,g2b,g3a,g3b,g4,g5a,g5b/_r170_verify/_r170_register | 欠账：154件T3待执行、未登记979件、重名10条、OSCAT 39件待决策 | 战报 BATTLE_REPORT_R170_PLCFIELD.md 飞书已发
R171-VENDORLIB | 2026-12-09 10:5x | 厂商行业库分析与导入 | +44 入库（自研 38 / 导入 6），撤稿 38 | registry 6704→6749 死链 0 全T2 | 桶 DL_Process+31 DL_Motion+7 | 闸门 40/40 换序 12/12 负向 4/4(E048/E006+E007/E037/E032) 撞名 0 注释达标 40/40 | **清单 30+ 库中仅 2 个可合法获取**：Siemens(LConSMC/LPrint/LPMLV2022/LKinCtrl/SIMOCRANE/LBP/VASS)、Beckhoff(TF8310/8360/8540/8560/5050/5055/3650/5200/5430/8000/8400)、B&R mapp 全系、Rockwell PlantPAx、Omron XR007/XR012、CODESYS SoftMotion/Energy 均为闭源商业库（需账号或付费，许可证禁止再分发）→ 不可导入；开源仅 OSCAT 与 PackML-CODESYS | **OSCAT 许可定性更正落地**：_import_run.py 原硬编码 GPL-3.0 拦截，oss_batch 白名单已加 OSCAT-Custom 并在文件头+registry 强制署名（依据 OSCAT_LICENSE 1.2 免费/可商用/可再分发/无传染性） | **导入线 +6**：OSCAT 801 POU→cand 111→accepted 39，但独立复闸发现 33 件不可编译（引用 oscat_STRING250/oscat_HOLIDAY_DATA_0_29/oscat_pt_ARRAY 等内部类型，库内无符号），按铁律全部撤下至 _quarantine/r171_dep_unresolved；闭包复闸：可解 0 / 无符号 30 / 有对应仍编不过 3 | PackML-CODESYS 3 件因 E_PackMLState 枚举缺失撤下（库内已有 26 件 PackML 规范件，无需补） | **采集器修 2 处真实缺陷**：①split_units 复位 cur 置 [] 而非 None → 一文件多单元必 IndexError（Siemens S7 仓 units 0→21）②文件缺 END_xxx 时整件被静默丢弃（PackML 4/5 件被丢）→ 按开头 kind 补齐收尾关键字（结构补全不改算法体）；附带 UNIT 正则支持带引号 POU 名（SCL 导出 FUNCTION "NAME"） | **自研 +38（clean-room 零代码复制）**：A 卷绕张力 8 / B 塑料温控 8 / C 风电电力 8 / D 起重运动学 6 / E 过程楼宇包装 8；选题由 _r171_pre.py 域覆盖扫描器驱动（51 主题词，只在零覆盖开题，零覆盖 21 个） | **重大判例：编译通过≠算法正确**——Delta 正/逆解初版"三球求交"编译通过但数值回代误差 460mm；三轮定位出两个真实错误：①约束方程竖直项符号错（穷举验证定为 -psi-acos(K/rho)）②漏切向偏移 t=C·t_i（平行四边形从动臂必须计入）；修正后 9.11e-07mm 自洽；Scara 回代 1.27e-13mm 一次通过 → **运动学/几何类件必须做数值回代，闸门只证语法不证算对** | 撤稿 2 件自研（FB_DL_HeaterBreakDetect/FB_DL_CraneAntiSway 与既有件语义重复，未改名蒙混）；预检漏检真因是 tags 用连写形式（heaterbreakdetect/antisway），已补连写关键词并复查确认两域已正确移出零覆盖 | 推送 REST commit 0ce46241（41 条目，远端 6/6 字节核验）；飞书群已发（om_x100b7ebf8af148a8b3e5cc0a07434b1） | 欠账：44 件 T3 待执行、OSCAT 33 件需连带导入内部 DUT 属整体移植决策待裁决、未登记 979 件、重名 10 条 | 战报 BATTLE_REPORT_R171_VENDORLIB.md
R172-OSCATDUT | 2026-12-09 18:5x | OSCAT 内部 DUT 移植（创始人指令） | +138 入库（救回隔离件 20 / DUT 81 / 平台函数 7 / 原名桥接 15 / 上游依赖 15） | registry 6749→6887 独立语义 6141→6270 死链 0 全T2 | 新增子库 DL_Types（81 件 DUT） | 闸门 138/138 换序 3/3 负向 3/3(E048/E006+E007/E052) 撞名 0 OSCAT署名 116/116 | **R171 失败真因**：`eclipse-oscat/oscat-libs-archive` 的 807 个 .st 里一个 TYPE 定义都没有（只有 POU）；类型在同仓历史发布包 `OSCAT_BASIC_LIB/ARCHIVE/rel336/oscat_basic_336.lib` 与 `OSCAT_NETWORK_LIB/Archive/net135/codesys_network_135.lib` 里；.lib 是 CODESYS 旧二进制格式（魔数 CoDeSys+，非 ZIP）但 TYPE 块明文可提取；且 .lib 是旧版（STRING(30) 无前缀）而 POU 用新版 oscat_ 前缀别名 —— 两代 OSCAT 错配 | **三处编译器方言差异（实测）**：①多维下标 M[i][j] 报 E045 只接受 M[i,j] → 5 件 162 处语法归一（索引值与赋值零改动）②别名指向结构体 TYPE X : SOME_STRUCT 致字段解析失败 E048 → 14 个别名展开为完整 STRUCT ③指针下标 PT[i] 报 E059 → oscat_pt_ARRAY 无解，3 件留隔离 | **平台层自研 7 件**：GET_CHAR/SHL_WORD/SHR_DWORD/SHL_DWORD/ROR_DWORD/ROL_DWORD/LIMIT_INT 在 archive 与全部 .lib/.pro 中定义出现 0 次（属平台适配层，随 PLC 运行时库提供）；GET_CHAR 三轮修正：STRING_TO_INT 语义错→MID 参数顺序错(L=长度,P=起始)→终版 CHR_TO_STRING 构造 chr(32..126) 查表 + FIND；FIND 基准经上游 CHARNAME.st 的 LEFT(s,pos-1) 反证为 1-based；数值验证 95/95 可打印 ASCII 正确、chr(31)/chr(127)/越界返回 0 | **依赖件 12 入库 / 9 隔离**：ARRAY_VAR/TO_UPPER/BIT_OF_DWORD/MD5_AUX/MODR/MULTIME/SIGN_R/FLOOR2/_DWORD_TO_REAL 等按规范改名入库；9 件导入后仍编不过（DINT_TO_STRING 格式参数 E032 / VOID_GREATER 泛型比较 E073 / REAL_TO_DW 调用参数 E089）→ 隔离至 _quarantine/r172_dep_uncompilable；**事故**：该 9 件曾误接入复闸常驻集致全批 33 件连坐 FAIL，发现后立即撤出，复闸恢复 20 件 PASS —— 铁律：不可编译件绝不入常驻支撑集 | 工具修 3 处：gendep 描述块需逐行状态机包注释（heredoc 转义致 DESC 正则失效留裸文本 E007）；xref 须跳过注释行（否则污染「原 POU XXX」溯源）；recheck 正则 \b 经 heredoc 变 chr(8) 退格符致 extra 永不匹配（EASTER 因此少救 1 件，修复后 20 件） | 剩余 13 件留隔离：3 件卡指针（编译器硬障碍）/ 8 件依赖已隔离的不可编译依赖 / GENSIN 小写原名桥接未覆盖 / PackML 枚举（库内已有 26 件规范件无需补） | 推送 REST commit 见战报；欠账：138 件 T3 待执行、13 件隔离件待方言适配、9 件依赖件隔离中 | 战报 BATTLE_REPORT_R172_OSCATDUT.md
R177 | 2026-12-12 08:27 | MIXED(v5) | +40 (主线 40 / C2ST 0 / 存量 0) | B7+22 B4+9 B5+9 | registry 6981→7021 独立语义 6358→6398 死链 0 全T2 | 闸门 40/40 PASS 换序 8/8 负向 3/3(E048/E006+E007/E037) 撞名 0 归桶预演 40/40 一致 | 复杂度 C1 5/C2 24/C3 9/C4 2（复杂 11≤12）| 域覆盖扫描 111 域 18 域全零、760 词 494 词全零，选题全部零覆盖 | 数值回代 52 项全过：修 3 处系数错（锡槽比流量 0.05→0.0005、钢化需压 0.42→23.0、压片力 0.0065→0.0404）+ 1 处符号错（维纳分位左尾未取负，P10 由 +125h 纠正为 34.2h）+ 8 处验收向量数字按实算更正 | C2ST 0 件（22 条 ready 全属库内已覆盖域，转译仅得类型替换级增量，按铁律不动）| 存量消费 0 件（磁盘 1.70GB 逼近拒跑线，控写入量）| 三方对账异常：registry 7021≡唯一路径 7012，磁盘 8009，未登记 997 历史遗留本轮 0 贡献 | 工具欠账 catalog_gen 不认 DL_Comm/DL_Diag | 战报 BATTLE_REPORT_MIXED_0827.md
