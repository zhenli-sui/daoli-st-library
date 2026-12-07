(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotTendBufferSizing
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   上下料缓冲区容量与饿死/堵塞概率：
 *      缓冲件数 = ⌈机器人停机修复时间 /（机床节拍×工位数）⌉；
 *      饿死概率 ≈ MTTR/(MTBF+MTTR)；堵塞概率由机器人节拍×工位数与机床节拍之比给出。
 *      为什么两个概率都要算：缓冲区只能吸收一种失效——机床等料；机器人慢导致的堵塞，
 *      加缓冲会越加越糟（缓冲满、机床被堵），必须靠减节拍或加工位而不是加料道。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 机器人/机床节拍 s、MTBF 与 MTTR h、并联工位数
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRobotCycleS   : REAL                       ｜ 机器人单循环 s
// [IN  ] fMachineCycleS : REAL                       ｜ 机床节拍 s
// [IN  ] fMtbfH         : REAL                       ｜ 机器人平均无故障时间 h
// [IN  ] fMttrH         : REAL                       ｜ 机器人平均修复时间 h
// [IN  ] nStations      : INT                        ｜ 并联工位数
// [OUT ] fBufferUnits   : REAL                       ｜ 所需缓冲件数
// [OUT ] fStarvePct     : REAL                       ｜ 机床饿死概率 %
// [OUT ] fBlockPct      : REAL                       ｜ 堵塞概率 %
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fUp            : REAL                       ｜ 缓冲需求原始值
// [LOC ] fRatio         : REAL                       ｜ 机床/机器人产能比
// 计算口径 / formula: N=⌈3600·MTTR/(T_m·nS)⌉；P_starve=A/(A+B)；P_block=max(0,1−T_m/(T_r·nS))
// 调用示例 / usage:
//   bV := FC_DL_RobotTendBufferSizing(fRobotCycleS := 22.0, fMachineCycleS := 30.0,
//                 fMtbfH := 100.0, fMttrH := 0.10, nStations := 2,
//                 fBufferUnits => fB, fStarvePct => fS, fBlockPct => fK, bOk => bOk);
//         // 缓冲 6 件；饿死 0.10%；堵塞 0%（机器人有余量）
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotTendBufferSizing : BOOL
VAR_INPUT
    fRobotCycleS   : REAL                      ;  // 机器人单循环 s / Robot cycle time
    fMachineCycleS : REAL                      ;  // 机床节拍 s / Machine cycle time
    fMtbfH         : REAL                      ;  // 机器人平均无故障时间 h / Robot MTBF
    fMttrH         : REAL                      ;  // 机器人平均修复时间 h / Robot MTTR
    nStations      : INT                       ;  // 并联工位数 / Parallel stations
END_VAR
VAR_OUTPUT
    fBufferUnits   : REAL                      ;  // 所需缓冲件数 / Required buffer units
    fStarvePct     : REAL                      ;  // 机床饿死概率 % / Starvation probability
    fBlockPct      : REAL                      ;  // 堵塞概率 % / Blocking probability
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fUp            : REAL                      ;  // 缓冲需求原始值 / Raw buffer demand
    fRatio         : REAL                      ;  // 机床/机器人产能比 / Capacity ratio
END_VAR
VAR CONSTANT
    DL_BF_SEC_H          : REAL       := 3600.0        ;  // 秒/小时 / Seconds per hour
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotTendBufferSizing := FALSE;
bOk := FALSE;
fBufferUnits := 0.0; fStarvePct := 0.0; fBlockPct := 0.0;

(* 段 1：全域闸 *)
IF (fRobotCycleS < 2.0) OR (fRobotCycleS > 600.0) THEN RETURN; END_IF;  // 机器人节拍越界 / Robot cycle out of range
IF (fMachineCycleS < 1.0) OR (fMachineCycleS > 3600.0) THEN RETURN; END_IF; // 机床节拍越界 / Machine cycle out of range
IF (fMtbfH < 1.0) OR (fMtbfH > 10000.0) THEN RETURN; END_IF;           // MTBF 越界 / MTBF out of range
IF (fMttrH < 0.001) OR (fMttrH >= fMtbfH) THEN RETURN; END_IF;         // MTTR 越界 / MTTR out of range
IF (nStations < 1) OR (nStations > 8) THEN RETURN; END_IF;             // 工位数越界 / Stations out of range

(* 段 2：缓冲件数（向上取整） *)
fUp := DL_BF_SEC_H * fMttrH / (fMachineCycleS * INT_TO_REAL(nStations));
fBufferUnits := INT_TO_REAL(REAL_TO_INT(fUp));
IF fBufferUnits < fUp THEN
    fBufferUnits := fBufferUnits + 1.0;                                // 向上取整 / Ceiling
END_IF;
IF fBufferUnits < 1.0 THEN fBufferUnits := 1.0; END_IF;                // 至少 1 件 / At least one

(* 段 3：饿死与堵塞 *)
fStarvePct := fMttrH / (fMtbfH + fMttrH) * 100.0;
fRatio := fRobotCycleS * INT_TO_REAL(nStations) / fMachineCycleS;
IF fRatio >= 1.0 THEN
    fBlockPct := 0.0;
ELSE
    fBlockPct := (1.0 - fRatio) * 100.0;
END_IF;

bOk := TRUE;
FC_DL_RobotTendBufferSizing := bOk;

END_FUNCTION
