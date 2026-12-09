(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorAlkaliBrineSaturationCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   氯碱盐水饱和度核算。
 *   由实测 NaCl 浓度与该温度下的饱和溶解度，算出饱和度百分比，
 *   低于下限提示补盐，避免电解槽浓度不足造成副反应。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NaCl 溶解度随温度变化（20 ℃ 约 360 g/L，60 ℃ 约 370 g/L）的经验关系
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : NaCl 浓度 0..450 g/L；盐水温度 0..100 ℃；饱和下限 0..100 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rNaclGpl          : REAL ｜ 实测 NaCl 浓度 g/L
// [IN] rTempC            : REAL ｜ 盐水温度 ℃
// [IN] rMinSatPct        : REAL ｜ 饱和度下限 %
// [OUT] rSatPct           : REAL ｜ 饱和度 %
// [OUT] rSolubilityGpl    : REAL ｜ 该温度饱和溶解度 g/L
// [OUT] bLow              : BOOL ｜ 低于下限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Sol=358+0.2*T；Sat=Nacl/Sol*100
// 调用示例 / usage:
//   rSat := FC_DL_ChlorAlkaliBrineSaturationCalc(305.0, 55.0, 90.0, rSat2, rSol, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ChlorAlkaliBrineSaturationCalc : REAL
VAR_INPUT
    rNaclGpl       : REAL   ; // 实测 NaCl 浓度 g/L
    rTempC         : REAL   ; // 盐水温度 ℃
    rMinSatPct     : REAL   ; // 饱和度下限 %

END_VAR
VAR_OUTPUT
    rSatPct        : REAL   ; // 饱和度 %
    rSolubilityGpl : REAL   ; // 该温度饱和溶解度 g/L
    bLow           : BOOL   ; // 低于下限
    bOk            : BOOL   ; // 参数合法

END_VAR
VAR
        rSol : REAL ;  // 饱和溶解度 g/L
END_VAR
        rSatPct := 0.0;
        rSolubilityGpl := 0.0;
        bLow := FALSE;
        bOk := FALSE;
        IF (rTempC < 0.0) OR (rTempC > 100.0) THEN
            RETURN;
        END_IF;
        IF (rNaclGpl < 0.0) OR (rNaclGpl > 450.0) THEN
            RETURN;
        END_IF;
        (* 溶解度按线性经验式近似，区间内误差 <2 % *)
        rSol := 358.0 + 0.2 * rTempC;
        rSolubilityGpl := rSol;
        rSatPct := rNaclGpl / rSol * 100.0;
        bLow := rSatPct < rMinSatPct;
        bOk := TRUE;
        FC_DL_ChlorAlkaliBrineSaturationCalc := rSatPct;
END_FUNCTION
