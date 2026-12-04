独立语义净增 +30（文件 +30，副本/改名 -0）
T2+ 占比 100%（本班新增件 30/30）
桶增量 B1+0 B2+0 B3+0 B4+10 B5+0 B6-10 B7+30 B8+0（B6−10 为口径修正位移，总数不变）
死链 0 ｜ 重复 0（全库重复组 378 未变）｜ 三方对账 OK（另有并行会话遗留 8 件未登记，本班不碰不计）

# BATTLE_REPORT_AUTHOR_0900 · 道莅工业 ST 库 R139 班

- 轮次：AUTHOR-R139 ｜ 时间：2026-12-04 09:28–10:1x ｜ 班型：AUTHOR
- 目标 +30 ｜ 实得 **+30** ｜ 累计 **4,001 / 10,000（40.0%）**，距中期 5,000 还差 999
- registry 4,600 ≡ 可读文件 4,600 ≡ counts 4,600；T2 2,096 → **2,126**；T0 1,146（占 28.6%，未触 40% 门槛）

## 一、班型判定
- 当日 IMPORT 班 0 且队列 89 仓未收割 → 字面命中 IMPORT；但连续 9 班导入净增 0（四仓探针均为 C++/C#/Rust/配置，非 ST），
  按 IMPORT 班第 6 条「连续 2 班净增 <10 转 AUTHOR」转 **AUTHOR 班**。
- MAINTAIN 判据 T0 占比 28.6% < 40%，未触发。

## 二、三包产出（30 件，全 clean-room / MIT / original-author）
1. **B4 IEC 61850 报文层 10 件**（DL_MathData，此前全库 0 件）
   BER-TLV 头编/解码（拒收不定长、前导 0、长式非最短）｜MMS Initiate（localDetail 补前导 0、85 位服务位串）｜
   MMS Read（五层套标签）｜MMS Write（bool/int/uint 最短编码）｜ObjectName 三 choice（出偏移长度不复制串）｜
   GOOSE 头（Length 从 APPID 起算）｜SV ASDU 头（smpCnt 按每秒样本数回绕）｜GOOSE 重发节拍（2 倍退避封顶 T0）｜
   UtcTime（2^-24 秒分数 + 品质字节）
2. **B7 制药·口服固体制剂 10 件**（DL_Process；既有仅 Tablet* 压片 6 件，无重叠）
   湿法制粒粘合剂配比｜流化床干燥终点（温度差+保持双条件）｜Ergun 最小流化速度｜总混均匀度（n−1 标准差）｜
   包衣增重（分母为片芯）｜包衣喷雾热平衡｜压片剔废延时（整圈进位+阀响应扣除）｜除尘吸风（实测风量比对）｜
   清洁验证 MACO/μg·cm⁻²/10 ppm 三判据｜干法制粒带密度与滚压比
3. **B7 铸造·熔炼与造型 10 件**（DL_Process；既有 7 件，无重叠）
   炉料按收得率反算｜碳当量 CE 与共晶度 Sc｜液相线与过热度窗口｜球化剂（先脱硫耗镁再加残余）｜
   孕育剂与随流给料速率｜型砂灼失补充量｜落砂旧砂回用率｜抛丸循环（泊松未击中比例）｜冒口模数反解｜
   落砂前冷却时间（集总热容，附 Bi 判据）

## 三、质量与闸门
- 逐件 `plc --check`：**30/30 PASS**（另起进程直调 plc.exe，剥 ANSI，按 error 行判定）
- 负向对照 **3/3**：E007 缺 END_FUNCTION、E048 未解析引用、E004 符号重复
- 示例联合编译（组件+case 合并单元）：**30/30 PASS**
- 编目工具生成示例：DL_MathData 783 份 / DL_Process 1,049 份；类别抽检 16/20、18/20
- 新件分档 **T2 30/30**；净增 0 副本、0 改名、0 重入库；norm_key 撞键 0，重复组 378 未变

## 四、撞库与撤件（本班实发）
- 撤 4 件自写 DNP3（LinkHeader/LinkCtrl/LinkConfirm/TransportSeg）：磁盘 09:24 已有另一会话写入的 8 件 DNP3（未登记、设计不同），
  同一上游语义不得两边各算一次，主动让位。
- 撤 1 件 CastingSandMetalRatioCalc：归桶回归暴露既有 `FC_DL_SandToMetalRatioCalc`（砂铁比）同义。
- 未落笔 1 件 GreenSandCompactabilityCalc：既有同名且已登记（含 GreenSandMoistureTargetCalc），改用冒口模数件补位。

## 五、口径变更（附全库回归）
- `unit_audit` B4 判据补 `61850 / mms / goose / iec61850`（COMM_KW 与 bucket_of 内联两处）：全库位移 0。
- B7 判据补 `casting / 铸造 / foundry`：全库位移 **10 件 B6→B7**（CastingSolidification / MoldingLineSand / GreenSandMoisture /
  SandToMetalRatio / MullerBatchWeight / BentoniteAdditive / GreenSandCompactability / MoldClampForce / PouringTime / CoreSandBakeCurve），
  均属铸造与型砂，归 B7 正确；总数与独立语义不变。

## 六、并行会话异常（需创始人裁决是否重复触发）
- 09:24:47 有 8 个 DNP3 件（Crc16/AppCtrl/LinkFrame/LinkCtrl/GroupClassify/QualifierRangeLen/Time48ToDays/IinDecode）整批落盘，
  时间戳同批、设计口径与本会话不同，且至今未登记 → 判定为**重复触发的另一班次**。
- 本班处置：不删除、不登记、不计入，避免两地各写一遍同一语义；建议核查 automation 是否对同一时刻排了两次触发。

## 七、自审修 5 处真缺陷（写死）
1. MMS Initiate 内容长度：写成 `16+nGap+3+3+3+13`（实为 38+nGap），正确 `(2+nGap)+3+3+3+14`；且 nGap 应为 3/4（02 hi lo / 02 00 hi lo），
   其所在 TLV 的长度字节是 `nGap+1`。三处连带错。
2. MMS Read/Write 的 invokeID 一律写 02 01 xx：>127 时最高位被当符号位，对端读成负数 → 改按需升 2 字节并重算外层长度。
3. 除尘件 `bAdequate` 是自证（先 rSlotMps:=rCaptureMps 再比较）→ 改由实测风量与所需风量比对。
4. 滚压比 `rLineSpeed/(rFeedScrewRpm*0.01)` 用无来源系数 0.01 → 改显式螺距 `v_roll/(pitch×rpm)`。
5. 流化床干燥保持判据用常量 TRUE 计时 → 改按实况 `rGap<=rDeltaT` 刷新，避免保持时间虚计。

## 八、收尾
- 飞书战报已发代码群（--as bot，不进私聊）；AUTHOR_LOG / CHANGELOG v3.19.0 / NOTICE AUTHOR-R139 已追加；
  QUALITY_DEBT 第九节登记（本班欠账 0 + 3 条已知边界）；commit 与 push 见推送段；`.round.lock` 已删。
- R140 P0：① 先裁决并行触发问题，再决定 DNP3 归谁登记（8 件已在盘）② B4 余 802：IEC 60870-5-104 APCI/ASDU 或
  Modbus-TCP 事务层 ③ B7 余 2,061 仍是最大缺口，可选制药无菌灌装（仅 Lyo*/Autoclave 8+1 件）或港口岸桥 ④ T0 1,146 连续 5 班未降，建议主动插一班 MAINTAIN
  ⑤ 散件未登记 998 件待 tidy（≤45/轮）。
- **算术**：30/班 → 5,000 还差 999（约 34 班）；10,000 还差 5,999（约 200 班）。
