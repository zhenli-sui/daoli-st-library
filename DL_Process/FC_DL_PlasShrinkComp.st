(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasShrinkComp
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑注塑（塑料注射成型）
 * 功能 (Function)       :
 *   按材料收缩率反算模具型腔尺寸（流向/横向分别处理）。
 *     收缩是"制品从模腔缩"，故模腔 = 制品 /(1 − s)，不是 ×(1 + s)。
 *     两者在 s=2% 时差 0.04%，单件 200 mm 上就是 0.08 mm——正好吃掉一半公差，
 *     这正是"按 ×(1+s) 放缩量、尺寸系统性偏小"的老问题。
 *     各向异性差（流向 vs 横向）超 1.5% 时提示需做模流校核，不允许单一放缩量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 294-4（模塑收缩率测定）、ASTM D955、ISO 1133 / GB/T 3682（熔体质量流动速率）、注射机厂商手册锁模力与注射量标定章节；公式形式在件内注释给出，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 长度 mm；收缩率 %（0.05..8）；输出各向异性差（百分点）
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPartLen       : REAL                   ｜ 制品流向长度 mm
// [IN  ] fPartWid       : REAL                   ｜ 制品横向宽度 mm
// [IN  ] fShrinkFlow    : REAL                   ｜ 流向收缩率 %
// [IN  ] fShrinkCross   : REAL                   ｜ 横向收缩率 %
// [OUT ] fMoldLen       : REAL                   ｜ 型腔流向尺寸 mm
// [OUT ] fMoldWid       : REAL                   ｜ 型腔横向尺寸 mm
// [OUT ] fAnisoPct      : REAL                   ｜ 各向异性差 百分点
// [OUT ] bHighAniso     : BOOL                   ｜ 各向异性超 1.5 点
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: mold = part/(1 − s/100) ；aniso = sFlow − sCross
// 调用示例 / usage:
//   bV := FC_DL_PlasShrinkComp(fPartLen := 200.0, fPartWid := 80.0, fShrinkFlow := 2.0,
//             fShrinkCross := 1.4, fMoldLen => fL, fMoldWid => fW, fAnisoPct => fA,
//             bHighAniso => bH, bOk => bOk);
//     // 200/0.98 = 204.08 mm；80/0.986 = 81.14 mm；各向异性 0.6 点
// 扫描周期 / scan:  模具设计/改模时一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasShrinkComp : BOOL
VAR_INPUT
    fPartLen       : REAL                  ;  // 制品流向长度 mm / Part length along the flow direction
    fPartWid       : REAL                  ;  // 制品横向宽度 mm / Part width across the flow direction
    fShrinkFlow    : REAL                  ;  // 流向收缩率 % / Shrinkage along flow in percent
    fShrinkCross   : REAL                  ;  // 横向收缩率 % / Shrinkage across flow in percent
END_VAR
VAR_OUTPUT
    fMoldLen       : REAL                  ;  // 型腔流向尺寸 mm / Mould length along flow in millimetres
    fMoldWid       : REAL                  ;  // 型腔横向尺寸 mm / Mould width across flow in millimetres
    fAnisoPct      : REAL                  ;  // 各向异性差 百分点 / Anisotropy difference in percentage points
    bHighAniso     : BOOL                  ;  // 各向异性超 1.5 点 / Anisotropy above 1.5 points
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_SH_MAX_PCT        : REAL       := 8.0           ;  // 收缩率上限 % / Shrinkage upper bound in percent
    DL_ANISO_LIM         : REAL       := 1.5           ;  // 各向异性告警门限 点 / Anisotropy warning threshold in points
END_VAR

(* 段 0：出口预置 *)
FC_DL_PlasShrinkComp := FALSE;
bOk := FALSE; bHighAniso := FALSE;
fMoldLen := 0.0; fMoldWid := 0.0; fAnisoPct := 0.0;

(* 段 1：全域闸 *)
IF (fPartLen < 1.0) OR (fPartLen > 5000.0) THEN RETURN; END_IF;                  // 长度越界 / Length out of range
IF (fPartWid < 1.0) OR (fPartWid > 5000.0) THEN RETURN; END_IF;                  // 宽度越界 / Width out of range
IF (fShrinkFlow < 0.05) OR (fShrinkFlow > DL_SH_MAX_PCT) THEN RETURN; END_IF;    // 流向收缩越界 / Flow shrinkage out of range
IF (fShrinkCross < 0.05) OR (fShrinkCross > DL_SH_MAX_PCT) THEN RETURN; END_IF;  // 横向收缩越界 / Cross shrinkage out of range

(* 段 2：计算（分母 1−s/100 在 s≤8 时恒 ≥0.92，结构性不除零） *)
fMoldLen := fPartLen / (1.0 - fShrinkFlow / 100.0);     // 流向型腔尺寸 / Mould length
fMoldWid := fPartWid / (1.0 - fShrinkCross / 100.0);    // 横向型腔尺寸 / Mould width
fAnisoPct := fShrinkFlow - fShrinkCross;                // 各向异性差 / Anisotropy difference
IF fAnisoPct < 0.0 THEN
    fAnisoPct := -fAnisoPct;                            // 取绝对值 / Absolute value
END_IF;
bHighAniso := fAnisoPct > DL_ANISO_LIM;                 // 超门限提示模流校核 / Mould-flow review hint
bOk := TRUE;
FC_DL_PlasShrinkComp := bOk;

END_FUNCTION
