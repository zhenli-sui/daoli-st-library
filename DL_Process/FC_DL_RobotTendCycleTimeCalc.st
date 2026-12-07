(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotTendCycleTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   机器人上下料单件节拍分解与小时产能：
 *      周期 = 上料 + 下料 + 空行程 + 等待 + 换夹，单件节拍 = 周期/模腔数，产能 = 3600/周期×腔数。
 *      为什么必须把"等待"单列：机床加工时间由工艺决定，机器人再快也被机床卡住，
 *      不把等待拆出来就会得出"换更快机器人可提产"的错误结论，实际瓶颈在机床。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 各段秒数、腔数 1~8；等待段为机床加工占用机器人的时间
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLoadS         : REAL                       ｜ 上料动作 s
// [IN  ] fUnloadS       : REAL                       ｜ 下料动作 s
// [IN  ] fTravelS       : REAL                       ｜ 空行程 s
// [IN  ] fWaitS         : REAL                       ｜ 等待机床 s
// [IN  ] fToolS         : REAL                       ｜ 换夹/开合 s
// [IN  ] nCavity        : INT                        ｜ 模腔/工位数
// [OUT ] fCycleS        : REAL                       ｜ 整周期 s
// [OUT ] fTactS         : REAL                       ｜ 单件节拍 s
// [OUT ] fPartsPerHour  : REAL                       ｜ 小时产能 件/h
// [OUT ] bBottleneck    : BOOL                       ｜ 等待占比 > 30%（机床瓶颈）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fSum           : REAL                       ｜ 动作时间合计 s
// [LOC ] fWaitShare     : REAL                       ｜ 等待占比 %
// 计算口径 / formula: T=T_l+T_u+T_t+T_w+T_tool；tact=T/n；pph=3600/T·n
// 调用示例 / usage:
//   bV := FC_DL_RobotTendCycleTimeCalc(fLoadS := 8.0, fUnloadS := 6.0, fTravelS := 5.0,
//                 fWaitS := 2.0, fToolS := 1.0, nCavity := 2,
//                 fCycleS => fT, fTactS => fTa, fPartsPerHour => fP, bBottleneck => bB, bOk => bOk);
//         // 周期 22 s；单件节拍 11 s；327 件/h
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotTendCycleTimeCalc : BOOL
VAR_INPUT
    fLoadS         : REAL                      ;  // 上料动作 s / Load motion time
    fUnloadS       : REAL                      ;  // 下料动作 s / Unload motion time
    fTravelS       : REAL                      ;  // 空行程 s / Idle travel time
    fWaitS         : REAL                      ;  // 等待机床 s / Wait for machine
    fToolS         : REAL                      ;  // 换夹/开合 s / Gripper actuation time
    nCavity        : INT                       ;  // 模腔/工位数 / Cavities per cycle
END_VAR
VAR_OUTPUT
    fCycleS        : REAL                      ;  // 整周期 s / Full cycle time
    fTactS         : REAL                      ;  // 单件节拍 s / Tact time per part
    fPartsPerHour  : REAL                      ;  // 小时产能 件/h / Parts per hour
    bBottleneck    : BOOL                      ;  // 等待占比 > 30%（机床瓶颈） / Machine-limited flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSum           : REAL                      ;  // 动作时间合计 s / Sum of motion times
    fWaitShare     : REAL                      ;  // 等待占比 % / Wait share
END_VAR
VAR CONSTANT
    DL_RT_SEC_H          : REAL       := 3600.0        ;  // 秒/小时 / Seconds per hour
    DL_RT_WAIT_WARN      : REAL       := 30.0          ;  // 等待占比告警 % / Wait share alert
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotTendCycleTimeCalc := FALSE;
bOk := FALSE; bBottleneck := FALSE;
fCycleS := 0.0; fTactS := 0.0; fPartsPerHour := 0.0;

(* 段 1：全域闸 *)
IF (fLoadS < 0.2) OR (fLoadS > 120.0) THEN RETURN; END_IF;             // 上料越界 / Load out of range
IF (fUnloadS < 0.2) OR (fUnloadS > 120.0) THEN RETURN; END_IF;         // 下料越界 / Unload out of range
IF (fTravelS < 0.1) OR (fTravelS > 120.0) THEN RETURN; END_IF;         // 空行程越界 / Travel out of range
IF (fWaitS < 0.0) OR (fWaitS > 600.0) THEN RETURN; END_IF;             // 等待越界 / Wait out of range
IF (fToolS < 0.0) OR (fToolS > 60.0) THEN RETURN; END_IF;              // 换夹越界 / Tool out of range
IF (nCavity < 1) OR (nCavity > 8) THEN RETURN; END_IF;                 // 腔数越界 / Cavity out of range

(* 段 2：周期与节拍 *)
fSum := fLoadS + fUnloadS + fTravelS + fWaitS + fToolS;
IF fSum <= 0.1 THEN RETURN; END_IF;                                    // 周期过小 / Cycle too small
fCycleS := fSum;
fTactS := fCycleS / INT_TO_REAL(nCavity);
fPartsPerHour := DL_RT_SEC_H / fCycleS * INT_TO_REAL(nCavity);

(* 段 3：瓶颈判定 *)
fWaitShare := fWaitS / fCycleS * 100.0;
bBottleneck := fWaitShare > DL_RT_WAIT_WARN;

bOk := TRUE;
FC_DL_RobotTendCycleTimeCalc := bOk;

END_FUNCTION
