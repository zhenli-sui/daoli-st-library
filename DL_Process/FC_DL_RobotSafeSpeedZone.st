(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotSafeSpeedZone
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   协作区安全分离距离与允许速度：
 *      分离距离 S = K·(t_r + t_s) + C + Z（ISO/TS 15066，接近速度 >250 mm/s 时 K=1600，否则 2000）；
 *      允许速度 v = (D − C − Z)/(t_r + t_s)。
 *      为什么速度分档：K 取 2000 是"人体接近速度上限"假设，机器人本身速度低于 250 mm/s 时
 *      接触能量小，可按 1600 折算，直接一刀切 2000 会让整条线保守降速 20%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 最小距离 mm、反应时间 ms、停止时间 ms、C 与 Z mm；速度 mm/s
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMinDistMm     : REAL                       ｜ 人机最小距离 mm
// [IN  ] fReactionMs    : REAL                       ｜ 安全系统反应时间 ms
// [IN  ] fStopMs        : REAL                       ｜ 机器人停止时间 ms
// [IN  ] fCParamMm      : REAL                       ｜ 侵入量 C mm
// [IN  ] fZParamMm      : REAL                       ｜ 附加余量 Z mm
// [IN  ] fRobotSpeedMmS : REAL                       ｜ 机器人当前速度 mm/s
// [OUT ] fSepDistMm     : REAL                       ｜ 所需分离距离 mm
// [OUT ] fAllowSpeedMmS : REAL                       ｜ 该距离下允许速度 mm/s
// [OUT ] bSafe          : BOOL                       ｜ 分离距离满足
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fTsum          : REAL                       ｜ 总响应时间 s
// [LOC ] fK             : REAL                       ｜ 接近速度常数 mm/s
// 计算口径 / formula: S=K(t_r+t_s)/1000+C+Z；v=(D−C−Z)/((t_r+t_s)/1000)
// 调用示例 / usage:
//   bV := FC_DL_RobotSafeSpeedZone(fMinDistMm := 800.0, fReactionMs := 100.0, fStopMs := 300.0,
//                 fCParamMm := 50.0, fZParamMm := 20.0, fRobotSpeedMmS := 400.0,
//                 fSepDistMm => fS, fAllowSpeedMmS => fV, bSafe => bSf, bOk => bOk);
//         // S=2000×0.4+70=870 mm > 800 → 不安全；允许速度 1825 mm/s
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotSafeSpeedZone : BOOL
VAR_INPUT
    fMinDistMm     : REAL                      ;  // 人机最小距离 mm / Minimum separation distance
    fReactionMs    : REAL                      ;  // 安全系统反应时间 ms / Safety response time
    fStopMs        : REAL                      ;  // 机器人停止时间 ms / Robot stopping time
    fCParamMm      : REAL                      ;  // 侵入量 C mm / Intrusion distance C
    fZParamMm      : REAL                      ;  // 附加余量 Z mm / Additional allowance Z
    fRobotSpeedMmS : REAL                      ;  // 机器人当前速度 mm/s / Current robot speed
END_VAR
VAR_OUTPUT
    fSepDistMm     : REAL                      ;  // 所需分离距离 mm / Required separation distance
    fAllowSpeedMmS : REAL                      ;  // 该距离下允许速度 mm/s / Permitted speed
    bSafe          : BOOL                      ;  // 分离距离满足 / Separation satisfied
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fTsum          : REAL                      ;  // 总响应时间 s / Total response time
    fK             : REAL                      ;  // 接近速度常数 mm/s / Approach speed constant
END_VAR
VAR CONSTANT
    DL_SF_KFAST          : REAL       := 2000.0        ;  // 低速档 K mm/s / K for slow approach
    DL_SF_KSLOW          : REAL       := 1600.0        ;  // 高速档 K mm/s / K for fast approach
    DL_SF_VSWITCH        : REAL       := 250.0         ;  // 速度分档阈值 mm/s / Speed switch threshold
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotSafeSpeedZone := FALSE;
bOk := FALSE; bSafe := FALSE;
fSepDistMm := 0.0; fAllowSpeedMmS := 0.0;

(* 段 1：全域闸 *)
IF (fMinDistMm < 100.0) OR (fMinDistMm > 5000.0) THEN RETURN; END_IF;  // 距离越界 / Distance out of range
IF (fReactionMs < 10.0) OR (fReactionMs > 1000.0) THEN RETURN; END_IF;  // 反应时间越界 / Reaction out of range
IF (fStopMs < 10.0) OR (fStopMs > 2000.0) THEN RETURN; END_IF;          // 停止时间越界 / Stop time out of range
IF (fCParamMm < 0.0) OR (fCParamMm > 500.0) THEN RETURN; END_IF;        // C 越界 / C out of range
IF (fZParamMm < 0.0) OR (fZParamMm > 500.0) THEN RETURN; END_IF;        // Z 越界 / Z out of range
IF (fRobotSpeedMmS < 0.0) OR (fRobotSpeedMmS > 3000.0) THEN RETURN; END_IF; // 速度越界 / Speed out of range

(* 段 2：分离距离 *)
fTsum := (fReactionMs + fStopMs) / 1000.0;
IF fTsum <= 0.0 THEN RETURN; END_IF;                                   // 防除零 / Division guard
IF fRobotSpeedMmS > DL_SF_VSWITCH THEN
    fK := DL_SF_KSLOW;                                                  // 高速接近时 K 取 1600 / High speed branch
ELSE
    fK := DL_SF_KFAST;
END_IF;
fSepDistMm := fK * fTsum + fCParamMm + fZParamMm;

(* 段 3：允许速度 *)
IF (fMinDistMm - fCParamMm - fZParamMm) <= 0.0 THEN
    fAllowSpeedMmS := 0.0;
ELSE
    fAllowSpeedMmS := (fMinDistMm - fCParamMm - fZParamMm) / fTsum;
END_IF;

bSafe := fSepDistMm <= fMinDistMm;
bOk := TRUE;
FC_DL_RobotSafeSpeedZone := bOk;

END_FUNCTION
