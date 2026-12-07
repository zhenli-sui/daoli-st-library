(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotGripForceRange
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   夹持力可行窗口：防滑下限 vs 防压上限：
 *      下限 F_min = m(g+a)·S/(2μ)（两爪摩擦夹持，μ 为衬垫-工件摩擦系数，S 为安全系数）；
 *      上限 F_max = p_allow·A。窗口为空即该工件不可用此夹爪搬运。
 *      为什么必须同时校验上限：现场只按"不打滑"加力，结果薄壁件/电池壳被夹变形，
 *      变形量在搬运工位看不出来，到装配工位才判定超差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 质量 kg、加速度 m/s²、摩擦系数、安全系数、衬垫面积 cm²、许用压强 kPa
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassKg        : REAL                       ｜ 工件质量 kg
// [IN  ] fAccMs2        : REAL                       ｜ 搬运加速度 m/s²
// [IN  ] fFriction      : REAL                       ｜ 衬垫摩擦系数
// [IN  ] fSafety        : REAL                       ｜ 防滑安全系数
// [IN  ] fPadAreaCm2    : REAL                       ｜ 单侧衬垫面积 cm²
// [IN  ] fMaxPressKpa   : REAL                       ｜ 工件许用接触压强 kPa
// [OUT ] fFminN         : REAL                       ｜ 防滑所需最小夹持力 N
// [OUT ] fFmaxN         : REAL                       ｜ 防压最大夹持力 N
// [OUT ] bFeasible      : BOOL                       ｜ 窗口非空
// [OUT ] fMarginN       : REAL                       ｜ 窗口余量 N
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fAccTotal      : REAL                       ｜ 总加速度 m/s²
// 计算口径 / formula: F_min=m(g+a)S/(2μ)；F_max=p·A/10；窗口 F_min ≤ F_max
// 调用示例 / usage:
//   bV := FC_DL_RobotGripForceRange(fMassKg := 5.0, fAccMs2 := 0.0, fFriction := 0.50, fSafety := 1.5,
//                 fPadAreaCm2 := 20.0, fMaxPressKpa := 300.0,
//                 fFminN => fMn, fFmaxN => fMx, bFeasible => bF, fMarginN => fG, bOk => bOk);
//         // 下限 73.6 N；上限 600 N；余量 526 N（可行）
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotGripForceRange : BOOL
VAR_INPUT
    fMassKg        : REAL                      ;  // 工件质量 kg / Workpiece mass
    fAccMs2        : REAL                      ;  // 搬运加速度 m/s² / Handling acceleration
    fFriction      : REAL                      ;  // 衬垫摩擦系数 / Pad friction coefficient
    fSafety        : REAL                      ;  // 防滑安全系数 / Anti-slip safety factor
    fPadAreaCm2    : REAL                      ;  // 单侧衬垫面积 cm² / Pad area per jaw
    fMaxPressKpa   : REAL                      ;  // 工件许用接触压强 kPa / Allowable contact pressure
END_VAR
VAR_OUTPUT
    fFminN         : REAL                      ;  // 防滑所需最小夹持力 N / Minimum grip force
    fFmaxN         : REAL                      ;  // 防压最大夹持力 N / Maximum grip force
    bFeasible      : BOOL                      ;  // 窗口非空 / Feasible window
    fMarginN       : REAL                      ;  // 窗口余量 N / Margin
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fAccTotal      : REAL                      ;  // 总加速度 m/s² / Total acceleration
END_VAR
VAR CONSTANT
    DL_G                 : REAL       := 9.81          ;  // 重力加速度 m/s² / Gravitational acceleration
    DL_GRIP_JAW          : REAL       := 2.0           ;  // 夹爪数 / Number of jaws
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotGripForceRange := FALSE;
bOk := FALSE; bFeasible := FALSE;
fFminN := 0.0; fFmaxN := 0.0; fMarginN := 0.0;

(* 段 1：全域闸 *)
IF (fMassKg < 0.05) OR (fMassKg > 500.0) THEN RETURN; END_IF;          // 质量越界 / Mass out of range
IF (fAccMs2 < 0.0) OR (fAccMs2 > 50.0) THEN RETURN; END_IF;            // 加速度越界 / Acceleration out of range
IF (fFriction < 0.10) OR (fFriction > 1.20) THEN RETURN; END_IF;       // 摩擦系数越界 / Friction out of range
IF (fSafety < 1.0) OR (fSafety > 3.0) THEN RETURN; END_IF;             // 安全系数越界 / Safety out of range
IF (fPadAreaCm2 < 1.0) OR (fPadAreaCm2 > 2000.0) THEN RETURN; END_IF;  // 面积越界 / Area out of range
IF (fMaxPressKpa < 5.0) OR (fMaxPressKpa > 5000.0) THEN RETURN; END_IF; // 压强越界 / Pressure out of range

(* 段 2：下限与上限 *)
fAccTotal := DL_G + fAccMs2;
fFminN := fMassKg * fAccTotal * fSafety / (DL_GRIP_JAW * fFriction);
fFmaxN := fMaxPressKpa * fPadAreaCm2 / 10.0;                           // kPa·cm²/10 = N / Newtons

(* 段 3：窗口 *)
fMarginN := fFmaxN - fFminN;
bFeasible := fMarginN >= 0.0;

bOk := TRUE;
FC_DL_RobotGripForceRange := bOk;

END_FUNCTION
