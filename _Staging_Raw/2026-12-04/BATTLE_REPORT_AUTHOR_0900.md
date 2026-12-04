独立语义净增 +30（文件 +30，副本/改名 -0）
T2+ 占比 100%（本班新增件 30/30）
桶增量 B1+0 B2+0 B3+0 B4+10 B5+0 B6-10 B7+30 B8+0（B6−10 为口径修正位移，总数不变）
死链 0 ｜ 重复 0（全库重复组 378 未变）｜ 三方对账 OK（另有并行会话遗留件未登记，本班不碰不计）

# BATTLE_REPORT_AUTHOR_0900 · 道莅工业 ST 库 R139 班

- 轮次 AUTHOR-R139 ｜ 09:28–10:1x ｜ 班型 AUTHOR ｜ 目标 +30，实得 **+30**
- 累计 **4,001 / 10,000（40.0%）**，距中期 5,000 还差 999；registry 4,600 ≡ 可读 4,600 ≡ counts 4,600
- T2 2,096 → **2,126**；T0 1,146（28.6%，未触 40% 门槛）
- 班型判定：当日 IMPORT=0、队列 89 仓未收割，字面命中 IMPORT；但连续 9 班导入净增 0（探针均非 ST），按 IMPORT 班第 6 条转 AUTHOR；T0 未达 40%，MAINTAIN 不触发。

## 一、三包产出（30 件，全 clean-room / MIT / original-author）
1. **B4 IEC 61850 报文层 10**（DL_MathData，此前全库 0 件）：BER-TLV 头编解码（拒收不定长/前导 0/长式非最短）｜
   MMS Initiate（localDetail 补前导 0、85 位服务位串）｜Read 五层套标签｜Write 三类 Data 最短编码｜
   ObjectName 三 choice（出偏移不复制串）｜GOOSE 头（Length 从 APPID 起算）｜SV ASDU（smpCnt 按每秒样本数回绕）｜
   GOOSE 2 倍退避封顶 T0｜UtcTime（2^-24 秒分数 + 品质字节）
2. **B7 制药·口服固体制剂 10**（DL_Process；既有仅 Tablet* 压片 6 件）：制粒粘合剂配比｜流化床干燥终点（双条件+冷却段）｜
   Ergun 最小流化速度｜总混均匀度（n−1 标准差、缺失点剔除）｜包衣增重（分母片芯）｜喷雾热平衡｜
   压片剔废延时（整圈进位+扣阀响应）｜除尘吸风（实测风量比对）｜清洁验证 MACO 三判据｜干法制粒带密度与滚压比
3. **B7 铸造·熔炼与造型 10**（DL_Process；既有 7 件）：收得率反算配料｜CE 与共晶度 Sc｜液相线与过热度窗口｜
   球化剂（先脱硫耗镁再加残余）｜孕育随流给料｜型砂灼失补充｜旧砂回用率｜抛丸循环（泊松未击中）｜
   冒口模数反解（含端面项）｜落砂前冷却时间（集总热容 + Bi 判据）

## 二、质量与闸门
- 逐件 `plc --check` **30/30 PASS**（另起进程直调 plc.exe，剥 ANSI，按 error 行判）
- 负向对照 **3/3**：E007 缺 END_FUNCTION ｜ E048 未解析引用 ｜ E004 符号重复
- 示例联合编译（组件+case 合并单元）**30/30**；编目工具生成 DL_MathData 783 / DL_Process 1,049 份
- 类别抽检 16/20、18/20（失败件均非本班新件，本班 30 件同口径全过）
- 新件分档 **T2 30/30**；0 副本 0 改名 0 重入库；norm_key 撞键 0

## 三、撞库与让位（实发）
- 撤 4 件自写 DNP3：磁盘 09:24 已有另一会话写入 10 件 DNP3（未登记、口径不同），同一语义不得两边各计，主动让位。
- 撤 1 件 CastingSandMetalRatioCalc：归桶回归暴露既有 `FC_DL_SandToMetalRatioCalc` 同义。
- 未落笔 1 件 GreenSandCompactabilityCalc：既有同名已登记，改用冒口模数件补位。

## 四、口径变更（附全库回归）
- B4 判据补 `61850/mms/goose/iec61850`（COMM_KW 与 bucket_of 两处）：全库位移 0。
- B7 判据补 `casting/铸造/foundry`：位移 **10 件 B6→B7**（CastingSolidification / MoldingLineSand / GreenSandMoisture /
  SandToMetalRatio / MullerBatchWeight / BentoniteAdditive / GreenSandCompactability / MoldClampForce / PouringTime /
  CoreSandBakeCurve），均属铸造与型砂，归 B7 正确；总数与独立语义不变。

## 五、并行会话异常（请裁决）
- 09:24:47 有 8 件 DNP3 同批落盘（10:0x 又增 2 件），设计口径与本会话不同、至今未登记 → 判为重复触发的另一班次。
- 本班处置：不删、不登记、不计入；建议核查 automation 是否对同一时刻排了两次触发。

## 六、自审修 5 处真缺陷（写死）
1. MMS Initiate 内容长度写成 `16+nGap+3+3+3+13`（实为 38+nGap），正确 `(2+nGap)+3+3+3+14`；nGap 应为 3/4，
   其 TLV 长度字节是 `nGap+1`。三处连带。
2. Read/Write 的 invokeID 一律 `02 01 xx`：>127 时最高位被当符号位、对端读成负数 → 按需升 2 字节并重算外层长度。
3. 除尘件 `bAdequate` 是自证（先 `rSlotMps:=rCaptureMps` 再比较）→ 改实测风量与所需风量比对。
4. 滚压比 `v/(rpm*0.01)` 用无来源系数 → 改显式螺距 `v_roll/(pitch×rpm)`。
5. 流化床保持判据用常量 TRUE 计时 → 改按实况 `rGap<=rDeltaT` 刷新，避免保持时间虚计。

## 七、收尾
- 飞书战报 om_x100b7e15e84cd8a0ce992314d43bbf0（--as bot，代码群）；AUTHOR_LOG / CHANGELOG v3.19.0 / NOTICE 已追加；QUALITY_DEBT 第九节（本班欠账 0 + 4 条已知边界）；本地 commit eaee0f3；远端 main → **fe3f898707**（40 blob，已抽验 3 件）；锁已删。
- R140 P0：① 先裁决并行触发，再定 DNP3 归谁登记 ② B4 余 802：IEC 60870-5-104 或 Modbus-TCP 事务层
  ③ B7 余 2,061 仍最大：制药无菌灌装（Lyo*/Autoclave 仅 9 件）或港口岸桥
  ④ T0 1,146 连续 5 班未降，建议插一班 MAINTAIN；散件 998 件待 tidy。
- **算术**：30/班 → 5,000 还差 999（约 34 班）；10,000 还差 5,999（约 200 班）。
