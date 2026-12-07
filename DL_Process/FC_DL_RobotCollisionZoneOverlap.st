(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotCollisionZoneOverlap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   双机共享工作空间球域重叠体积与安全间隙：
 *      有效半径 = 臂展 + 工具半径；间距 d；重叠为两球交（lens），
 *      V = π(R+r−d)²·(d²+2d(R+r)−3(R−r)²)/(12d)，占比 = V/小球体积。
 *      为什么要算体积而不是只算间隙：间隙为正是必要条件，但 50 mm 重叠的 lens 体积可能很小、
 *      实际只在极端姿态才撞；按体积占比分级（>5% 强制互锁、1%~5% 减速）比一刀切更可落地。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 臂展 mm、工具半径 mm、两基座中心距 mm；d 必须 > |R−r|
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fReach1Mm      : REAL                       ｜ 机器人 1 臂展 mm
// [IN  ] fReach2Mm      : REAL                       ｜ 机器人 2 臂展 mm
// [IN  ] fCenterDistMm  : REAL                       ｜ 基座中心距 mm
// [IN  ] fToolRadiusMm  : REAL                       ｜ 工具/工件包络半径 mm
// [OUT ] fOverlapRatio  : REAL                       ｜ 重叠体积占小球比 %
// [OUT ] fClearanceMm   : REAL                       ｜ 球域间隙 mm（负=重叠）
// [OUT ] bConflict      : BOOL                       ｜ 重叠占比 > 1%（需互锁/减速）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fR1            : REAL                       ｜ 有效半径 1 mm
// [LOC ] fR2            : REAL                       ｜ 有效半径 2 mm
// [LOC ] fD             : REAL                       ｜ 中心距 mm
// [LOC ] fSum           : REAL                       ｜ R1+R2
// [LOC ] fDif           : REAL                       ｜ |R1−R2|
// [LOC ] fLens          : REAL                       ｜ 重叠体积 mm³
// [LOC ] fSmall         : REAL                       ｜ 小球体积 mm³
// 计算口径 / formula: V=π(R+r−d)²(d²+2d(R+r)−3(R−r)²)/(12d)；ratio=V/(4πr_min³/3)
// 调用示例 / usage:
//   bV := FC_DL_RobotCollisionZoneOverlap(fReach1Mm := 1200.0, fReach2Mm := 1000.0,
//                 fCenterDistMm := 2300.0, fToolRadiusMm := 150.0,
//                 fOverlapRatio => fV, fClearanceMm => fC, bConflict => bC2, bOk => bOk);
//         // 有效半径 1350/1150；重叠 200 mm；占比约 1.2% → 减速区
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotCollisionZoneOverlap : BOOL
VAR_INPUT
    fReach1Mm      : REAL                      ;  // 机器人 1 臂展 mm / Reach of robot 1
    fReach2Mm      : REAL                      ;  // 机器人 2 臂展 mm / Reach of robot 2
    fCenterDistMm  : REAL                      ;  // 基座中心距 mm / Base centre distance
    fToolRadiusMm  : REAL                      ;  // 工具/工件包络半径 mm / Tool envelope radius
END_VAR
VAR_OUTPUT
    fOverlapRatio  : REAL                      ;  // 重叠体积占小球比 % / Overlap volume share
    fClearanceMm   : REAL                      ;  // 球域间隙 mm（负=重叠） / Sphere clearance
    bConflict      : BOOL                      ;  // 重叠占比 > 1%（需互锁/减速） / Interlock required
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fR1            : REAL                      ;  // 有效半径 1 mm / Effective radius 1
    fR2            : REAL                      ;  // 有效半径 2 mm / Effective radius 2
    fD             : REAL                      ;  // 中心距 mm / Centre distance
    fSum           : REAL                      ;  // R1+R2 / Radius sum
    fDif           : REAL                      ;  // |R1−R2| / Radius difference
    fLens          : REAL                      ;  // 重叠体积 mm³ / Lens volume
    fSmall         : REAL                      ;  // 小球体积 mm³ / Smaller sphere volume
END_VAR
VAR CONSTANT
    DL_PI                : REAL       := 3.14159265    ;  // 圆周率 / Pi
    DL_CZ_WARN           : REAL       := 1.0           ;  // 重叠告警占比 % / Overlap alert share
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotCollisionZoneOverlap := FALSE;
bOk := FALSE; bConflict := FALSE;
fOverlapRatio := 0.0; fClearanceMm := 0.0;

(* 段 1：全域闸 *)
IF (fReach1Mm < 200.0) OR (fReach1Mm > 4000.0) THEN RETURN; END_IF;    // 臂展越界 / Reach out of range
IF (fReach2Mm < 200.0) OR (fReach2Mm > 4000.0) THEN RETURN; END_IF;    // 臂展越界 / Reach out of range
IF (fCenterDistMm < 100.0) OR (fCenterDistMm > 10000.0) THEN RETURN; END_IF; // 间距越界 / Distance out of range
IF (fToolRadiusMm < 0.0) OR (fToolRadiusMm > 2000.0) THEN RETURN; END_IF;    // 工具半径越界 / Tool out of range

(* 段 2：有效半径与间隙 *)
fR1 := fReach1Mm + fToolRadiusMm;
fR2 := fReach2Mm + fToolRadiusMm;
fD := fCenterDistMm;
fSum := fR1 + fR2;
fDif := ABS(fR1 - fR2);
fClearanceMm := fD - fSum;                                             // 负值=重叠 / Negative means overlap
IF fD <= fDif THEN RETURN; END_IF;                                     // 一球含于另一球，几何退化 / Degenerate case

(* 段 3：重叠体积占比 *)
IF fClearanceMm >= 0.0 THEN
    fOverlapRatio := 0.0;
ELSE
    fLens := DL_PI * (fSum - fD) * (fSum - fD)
             * (fD * fD + 2.0 * fD * fSum - 3.0 * fDif * fDif) / (12.0 * fD);
    IF fR1 < fR2 THEN
        fSmall := 4.0 * DL_PI * fR1 * fR1 * fR1 / 3.0;
    ELSE
        fSmall := 4.0 * DL_PI * fR2 * fR2 * fR2 / 3.0;
    END_IF;
    IF fSmall > 0.0 THEN
        fOverlapRatio := fLens / fSmall * 100.0;
    END_IF;
END_IF;

bConflict := fOverlapRatio > DL_CZ_WARN;
bOk := TRUE;
FC_DL_RobotCollisionZoneOverlap := bOk;

END_FUNCTION
