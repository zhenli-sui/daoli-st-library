(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotToolWearComp
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   工具（夹爪/吸盘/焊枪）磨损后的 TCP 偏移补偿：
 *      偏移 = 实测 TCP − 标称 TCP（三轴），模长 = √(Δx²+Δy²+Δz²)；超限即要求换件或重标。
 *      为什么要按模长而不是单轴：磨损通常是三轴同时漂（衬垫压缩+销轴间隙），
 *      单轴阈值会把 15 mm 的三轴合成漂移放行，抓取位姿误差在长臂姿态下被放大 2~3 倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 三轴坐标 mm、磨损限 mm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fNomX          : REAL                       ｜ 标称 TCP X mm
// [IN  ] fNomY          : REAL                       ｜ 标称 TCP Y mm
// [IN  ] fNomZ          : REAL                       ｜ 标称 TCP Z mm
// [IN  ] fMeasX         : REAL                       ｜ 实测 TCP X mm
// [IN  ] fMeasY         : REAL                       ｜ 实测 TCP Y mm
// [IN  ] fMeasZ         : REAL                       ｜ 实测 TCP Z mm
// [IN  ] fWearLimitMm   : REAL                       ｜ 磨损限值 mm
// [OUT ] fOffX          : REAL                       ｜ X 偏移 mm
// [OUT ] fOffY          : REAL                       ｜ Y 偏移 mm
// [OUT ] fOffZ          : REAL                       ｜ Z 偏移 mm
// [OUT ] fNormMm        : REAL                       ｜ 偏移模长 mm
// [OUT ] bExceed        : BOOL                       ｜ 模长超限
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fSq            : REAL                       ｜ 平方和
// 计算口径 / formula: Δ=meas−nom；|Δ|=√(Δx²+Δy²+Δz²)
// 调用示例 / usage:
//   bV := FC_DL_RobotToolWearComp(fNomX := 1200.0, fNomY := 350.0, fNomZ := 800.0,
//                 fMeasX := 1202.0, fMeasY := 351.0, fMeasZ := 797.5, fWearLimitMm := 5.0,
//                 fOffX => fX, fOffY => fY, fOffZ => fZ, fNormMm => fN, bExceed => bE, bOk => bOk);
//         // 偏移 (+2, +1, −2.5)；模长 3.35 mm（未超 5 mm）
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotToolWearComp : BOOL
VAR_INPUT
    fNomX          : REAL                      ;  // 标称 TCP X mm / Nominal TCP X
    fNomY          : REAL                      ;  // 标称 TCP Y mm / Nominal TCP Y
    fNomZ          : REAL                      ;  // 标称 TCP Z mm / Nominal TCP Z
    fMeasX         : REAL                      ;  // 实测 TCP X mm / Measured TCP X
    fMeasY         : REAL                      ;  // 实测 TCP Y mm / Measured TCP Y
    fMeasZ         : REAL                      ;  // 实测 TCP Z mm / Measured TCP Z
    fWearLimitMm   : REAL                      ;  // 磨损限值 mm / Wear limit
END_VAR
VAR_OUTPUT
    fOffX          : REAL                      ;  // X 偏移 mm / X offset
    fOffY          : REAL                      ;  // Y 偏移 mm / Y offset
    fOffZ          : REAL                      ;  // Z 偏移 mm / Z offset
    fNormMm        : REAL                      ;  // 偏移模长 mm / Offset magnitude
    bExceed        : BOOL                      ;  // 模长超限 / Limit exceeded
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fSq            : REAL                      ;  // 平方和 / Sum of squares
END_VAR
VAR CONSTANT
    DL_TW_MAX            : REAL       := 50.0          ;  // 单轴合理上限 mm / Single-axis sanity bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotToolWearComp := FALSE;
bOk := FALSE; bExceed := FALSE;
fOffX := 0.0; fOffY := 0.0; fOffZ := 0.0; fNormMm := 0.0;

(* 段 1：全域闸（坐标绝对值合理性 + 限值） *)
IF ABS(fNomX) > 6000.0 THEN RETURN; END_IF;                            // 标称越界 / Nominal out of range
IF ABS(fNomY) > 6000.0 THEN RETURN; END_IF;
IF ABS(fNomZ) > 6000.0 THEN RETURN; END_IF;
IF ABS(fMeasX) > 6000.0 THEN RETURN; END_IF;                           // 实测越界 / Measured out of range
IF ABS(fMeasY) > 6000.0 THEN RETURN; END_IF;
IF ABS(fMeasZ) > 6000.0 THEN RETURN; END_IF;
IF (fWearLimitMm < 0.1) OR (fWearLimitMm > DL_TW_MAX) THEN RETURN; END_IF; // 限值越界 / Limit out of range

(* 段 2：偏移与模长 *)
fOffX := fMeasX - fNomX;
fOffY := fMeasY - fNomY;
fOffZ := fMeasZ - fNomZ;
fSq := fOffX * fOffX + fOffY * fOffY + fOffZ * fOffZ;
fNormMm := SQRT(fSq);

bExceed := fNormMm > fWearLimitMm;
bOk := TRUE;
FC_DL_RobotToolWearComp := bOk;

END_FUNCTION
