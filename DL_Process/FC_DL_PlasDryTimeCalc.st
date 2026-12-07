(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasDryTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   吸湿性材料干燥时间与露点达标判定。
 *     干燥是扩散控制过程，含水率按指数衰减，故干燥时间正比于 ln(初始/目标)，
 *     不是正比于含水率差——用差值线性外推会把 PA66 从 0.8% 烘到 0.05% 的 4 h 估成 1.5 h。
 *     基准时间由材料手册给定（0.20%→0.02% 对应 t0），本件按对数比例换算。
 *     露点不达标时延长时间无效：空气中的水分会反向渗透，必须先去修干燥机。
 *     干燥过度（>48 h）对 PA 会造成分子量下降，故给上限钳位与提示。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 含水率 %；时间 h；露点 ℃（负值合法）
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fInitMoistPct  : REAL                   ｜ 初始含水率 %
// [IN  ] fTargetMoistPct : REAL                   ｜ 目标含水率 %
// [IN  ] fBaseHours     : REAL                   ｜ 手册基准干燥时间 h
// [IN  ] fDewPointC     : REAL                   ｜ 干燥机露点 ℃
// [IN  ] fDewLimitC     : REAL                   ｜ 材料允许露点上限 ℃
// [OUT ] fDryHours      : REAL                   ｜ 所需干燥时间 h
// [OUT ] bDewOk         : BOOL                   ｜ 露点达标
// [OUT ] bOverDry       : BOOL                   ｜ 超 48 h 有过烘风险
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fLogRatio      : REAL                   ｜ 含水率对数比
// 计算口径 / formula: t = t0 · ln(init/target)/ln(0.20/0.02)
// 调用示例 / usage:
//   bV := FC_DL_PlasDryTimeCalc(fInitMoistPct := 0.80, fTargetMoistPct := 0.05, fBaseHours := 2.0,
//             fDewPointC := -25.0, fDewLimitC := -20.0,
//             fDryHours => fH, bDewOk => bD, bOverDry => bO, bOk => bOk);
//     // ln(16)/2.3026 = 1.204 → 2.41 h；露点 −25 优于 −20 达标
// 扫描周期 / scan:  换料/开班首件前一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasDryTimeCalc : BOOL
VAR_INPUT
    fInitMoistPct  : REAL                  ;  // 初始含水率 % / Initial moisture in percent
    fTargetMoistPct : REAL                  ;  // 目标含水率 % / Target moisture in percent
    fBaseHours     : REAL                  ;  // 手册基准干燥时间 h / Datasheet base drying time in hours
    fDewPointC     : REAL                  ;  // 干燥机露点 ℃ / Dryer dew point in Celsius
    fDewLimitC     : REAL                  ;  // 材料允许露点上限 ℃ / Maximum allowed dew point in Celsius
END_VAR
VAR_OUTPUT
    fDryHours      : REAL                  ;  // 所需干燥时间 h / Required drying time in hours
    bDewOk         : BOOL                  ;  // 露点达标 / Dew point within the limit
    bOverDry       : BOOL                  ;  // 超 48 h 有过烘风险 / Longer than 48 hours, over-drying risk
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fLogRatio      : REAL                  ;  // 含水率对数比 / Log moisture ratio
END_VAR
VAR CONSTANT
    DL_DRY_LNREF         : REAL       := 2.302585      ;  // ln(0.20/0.02) 基准对数比 / Log ratio of the datasheet reference pair
    DL_DRY_MAXH          : REAL       := 48.0          ;  // 过烘门限 h / Over-drying threshold in hours
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasDryTimeCalc := FALSE;
bOk := FALSE; bDewOk := FALSE; bOverDry := FALSE;
fDryHours := 0.0;

(* 段 1：全域闸 *)
IF (fInitMoistPct <= 0.0) OR (fInitMoistPct > 5.0) THEN RETURN; END_IF;      // 初始含水率越界 / Initial moisture out of range
IF (fTargetMoistPct <= 0.0) OR (fTargetMoistPct > 1.0) THEN RETURN; END_IF;   // 目标含水率越界 / Target moisture out of range
IF (fBaseHours <= 0.0) OR (fBaseHours > 24.0) THEN RETURN; END_IF;           // 基准时间越界 / Base time out of range
IF (fDewPointC < -80.0) OR (fDewPointC > 20.0) THEN RETURN; END_IF;          // 露点越界 / Dew point out of range
IF (fDewLimitC < -80.0) OR (fDewLimitC > 20.0) THEN RETURN; END_IF;          // 露点上限越界 / Dew limit out of range

(* 段 2：露点判定（露点越低越干，实际 ≤ 上限为达标） *)
bDewOk := fDewPointC <= fDewLimitC;

(* 段 3：时间换算（目标已干则 0，避免 ln<0 无意义） *)
IF fInitMoistPct <= fTargetMoistPct THEN
    fDryHours := 0.0;                                    // 已达标无需干燥 / Already dry
    bOk := TRUE;
    FC_DL_PlasDryTimeCalc := bOk;
    RETURN;
END_IF;
fLogRatio := LN(fInitMoistPct / fTargetMoistPct);        // 含水率对数比 / Log moisture ratio
fDryHours := fBaseHours * fLogRatio / DL_DRY_LNREF;      // 按对数比换算 / Scale by log ratio
IF fDryHours < 0.0 THEN fDryHours := 0.0; END_IF;        // 数值兜底 / Numeric floor
IF fDryHours > DL_DRY_MAXH THEN
    fDryHours := DL_DRY_MAXH;                            // 上限钳位 / Upper clamp
    bOverDry := TRUE;                                    // 过烘提示 / Over-dry hint
END_IF;
bOk := TRUE;
FC_DL_PlasDryTimeCalc := bOk;

END_FUNCTION
