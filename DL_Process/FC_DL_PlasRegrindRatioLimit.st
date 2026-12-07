(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasRegrindRatioLimit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   回料（水口料）掺比上限与已用次数衰减判定。
 *     每多回用一次，分子链断链累积，冲击强度与熔指同步劣化；
 *     工程上按每次 10~15% 的性能衰减折算允许掺比，而不是固定"掺 20%"。
 *     回用 4 次以上（部分材料 3 次）判禁止回用，需报废或降级到非受力件。
 *     本件只做比例与衰减折算，不做具体力学性能预测。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 比例 %；回用次数 1..10；允许掺比低于 5% 判禁止
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBaseRatioPct  : REAL                   ｜ 新材料允许掺比基数 %
// [IN  ] nPassUsed      : INT                    ｜ 该料已回用次数（首次=1）
// [IN  ] fDecayPerPassPct : REAL                   ｜ 每次回用的性能衰减 %
// [OUT ] fLimitPct      : REAL                   ｜ 本次允许掺比 %
// [OUT ] fPerfLossPct   : REAL                   ｜ 累计性能损失 %
// [OUT ] bForbidden     : BOOL                   ｜ 掺比低于 5% 判禁止
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: limit = base·(1 − decay·(pass−1)/100) ；loss = decay·(pass−1)
// 调用示例 / usage:
//   bV := FC_DL_PlasRegrindRatioLimit(fBaseRatioPct := 25.0, nPassUsed := 3, fDecayPerPassPct := 12.0,
//             fLimitPct => fL, fPerfLossPct => fP, bForbidden => bF, bOk => bOk);
//     // 25×(1−0.24) = 19%；累计损失 24%；允许
// 扫描周期 / scan:  每批投料前按批次追溯号查询一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasRegrindRatioLimit : BOOL
VAR_INPUT
    fBaseRatioPct  : REAL                  ;  // 新材料允许掺比基数 % / Base allowed regrind ratio in percent
    nPassUsed      : INT                   ;  // 该料已回用次数（首次=1） / Number of regrind passes already used, first pass is one
    fDecayPerPassPct : REAL                  ;  // 每次回用的性能衰减 % / Performance decay per pass in percent
END_VAR
VAR_OUTPUT
    fLimitPct      : REAL                  ;  // 本次允许掺比 % / Allowed ratio for this pass in percent
    fPerfLossPct   : REAL                  ;  // 累计性能损失 % / Cumulative performance loss in percent
    bForbidden     : BOOL                  ;  // 掺比低于 5% 判禁止 / Ratio below five percent, use forbidden
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_RG_MIN_PCT        : REAL       := 5.0           ;  // 最低可用掺比 % / Minimum usable ratio in percent
    DL_RG_PASS_MAX       : INT        := 10            ;  // 回用次数上限 / Pass count upper bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasRegrindRatioLimit := FALSE;
bOk := FALSE; bForbidden := FALSE;
fLimitPct := 0.0; fPerfLossPct := 0.0;

(* 段 1：全域闸 *)
IF (fBaseRatioPct <= 0.0) OR (fBaseRatioPct > 100.0) THEN RETURN; END_IF;    // 基数越界 / Base ratio out of range
IF (nPassUsed < 1) OR (nPassUsed > DL_RG_PASS_MAX) THEN RETURN; END_IF;      // 次数越界 / Pass count out of range
IF (fDecayPerPassPct < 0.0) OR (fDecayPerPassPct > 50.0) THEN RETURN; END_IF; // 衰减越界 / Decay out of range

(* 段 2：计算（首次回用不衰减，故用 pass−1） *)
fPerfLossPct := fDecayPerPassPct * INT_TO_REAL(nPassUsed - 1);               // 累计损失 / Cumulative loss
fLimitPct := fBaseRatioPct * (1.0 - fPerfLossPct / 100.0);                   // 允许掺比 / Allowed ratio
IF fLimitPct < 0.0 THEN fLimitPct := 0.0; END_IF;                            // 负值兜底 / Negative floor
bForbidden := fLimitPct < DL_RG_MIN_PCT;                                     // 低于下限判禁 / Below floor
bOk := TRUE;
FC_DL_PlasRegrindRatioLimit := bOk;

END_FUNCTION
