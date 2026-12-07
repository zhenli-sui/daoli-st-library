(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasPackHoldTimeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   保压时间与浇口冻结时间估算。
 *     浇口冻结经验式 t = K·h^1.6（h 为浇口最小厚度 mm，K 为材料冻结系数）。
 *     为什么指数是 1.6 而不是 2：冻结由一维传热与剪切生热共同控制，
 *     纯平方律会高估薄浇口冻结时间，导致保压延长、内应力上升。
 *     保压时间取冻结时间的 0.8 倍（冻结后再保压无补料效果，只增加应力）。
 *     若保压时间超过冷却段的 80%，说明浇口比制品壁厚得多，应先改浇口而不是加时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 浇口厚度 mm、冻结系数 s/mm^1.6；输出保压时间 s
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fGateThkMm     : REAL                   ｜ 浇口最小厚度 mm
// [IN  ] fFreezeK       : REAL                   ｜ 材料冻结系数 s/mm^1.6
// [IN  ] fCoolSec       : REAL                   ｜ 冷却时间 s
// [IN  ] fMaxHoldSec    : REAL                   ｜ 工艺允许最长保压 s
// [OUT ] fGateFreezeSec : REAL                   ｜ 浇口冻结时间 s
// [OUT ] fHoldSec       : REAL                   ｜ 建议保压时间 s
// [OUT ] bNeedLonger    : BOOL                   ｜ 保压超冷却段 80%（应改浇口）
// [OUT ] bClamped       : BOOL                   ｜ 保压被工艺上限截断
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: t_freeze = K·h^1.6 ；t_hold = 0.8·t_freeze（受上限截断）
// 调用示例 / usage:
//   bV := FC_DL_PlasPackHoldTimeCalc(fGateThkMm := 1.2, fFreezeK := 12.0, fCoolSec := 8.9,
//             fMaxHoldSec := 20.0, fGateFreezeSec => fG, fHoldSec => fH,
//             bNeedLonger => bN, bClamped => bC, bOk => bOk);
//     // 12×1.2^1.6 = 16.1 s；保压 12.9 s；冷却 8.9 s 的 80% 只有 7.1 s → 需改浇口
// 扫描周期 / scan:  试模阶段一次，量产按批复核；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasPackHoldTimeCalc : BOOL
VAR_INPUT
    fGateThkMm     : REAL                  ;  // 浇口最小厚度 mm / Minimum gate thickness in millimetres
    fFreezeK       : REAL                  ;  // 材料冻结系数 s/mm^1.6 / Material freeze coefficient
    fCoolSec       : REAL                  ;  // 冷却时间 s / Cooling time in seconds
    fMaxHoldSec    : REAL                  ;  // 工艺允许最长保压 s / Process hold time ceiling in seconds
END_VAR
VAR_OUTPUT
    fGateFreezeSec : REAL                  ;  // 浇口冻结时间 s / Gate freeze time in seconds
    fHoldSec       : REAL                  ;  // 建议保压时间 s / Recommended hold time in seconds
    bNeedLonger    : BOOL                  ;  // 保压超冷却段 80%（应改浇口） / Hold exceeds 80 percent of cooling
    bClamped       : BOOL                  ;  // 保压被工艺上限截断 / Hold time clamped by the process ceiling
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_HOLD_EXP          : REAL       := 1.6           ;  // 冻结经验指数 / Empirical freeze exponent
    DL_HOLD_SAFE         : REAL       := 0.8           ;  // 保压/冻结安全比 / Hold to freeze safety ratio
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasPackHoldTimeCalc := FALSE;
bOk := FALSE; bNeedLonger := FALSE; bClamped := FALSE;
fGateFreezeSec := 0.0; fHoldSec := 0.0;

(* 段 1：全域闸 *)
IF (fGateThkMm < 0.2) OR (fGateThkMm > 12.0) THEN RETURN; END_IF;      // 浇口厚度越界 / Gate thickness out of range
IF (fFreezeK < 2.0) OR (fFreezeK > 60.0) THEN RETURN; END_IF;          // 冻结系数越界 / Freeze coefficient out of range
IF (fCoolSec < 0.0) OR (fCoolSec > 900.0) THEN RETURN; END_IF;         // 冷却时间越界 / Cooling out of range
IF (fMaxHoldSec < 1.0) OR (fMaxHoldSec > 600.0) THEN RETURN; END_IF;   // 上限越界 / Ceiling out of range

(* 段 2：计算（h>0 已由闸保证，LN 自变量合法） *)
fGateFreezeSec := fFreezeK * EXP(DL_HOLD_EXP * LN(fGateThkMm));       // K·h^1.6 / Freeze time
fHoldSec := fGateFreezeSec * DL_HOLD_SAFE;                            // 冻结时间的 0.8 / Eighty percent of freeze
bNeedLonger := fHoldSec > (fCoolSec * DL_HOLD_SAFE);                  // 与冷却段比 / Compare with cooling segment
IF fHoldSec > fMaxHoldSec THEN
    fHoldSec := fMaxHoldSec;                                          // 工艺上限截断 / Clamp to ceiling
    bClamped := TRUE;
END_IF;
bOk := TRUE;
FC_DL_PlasPackHoldTimeCalc := bOk;

END_FUNCTION
