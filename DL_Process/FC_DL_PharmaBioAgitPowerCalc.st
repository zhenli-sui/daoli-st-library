(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioAgitPowerCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（细胞培养）
 * 功能 (Function)       :
 *   搅拌桨未通气功率、叶尖线速度与扭矩核算：
 *   P = Np × ρ × N³ × D⁵，N 为转/秒（**不是 rpm**）。
 *   ① rpm 必须先除 60 变 rps：直接把 rpm 代入会使功率高 60³ = 21.6 万倍，
 *      这类错误在初版里表现为"功率 5 MW 的 20 L 罐"，但很多人只会去怀疑 Np；
 *   ② 叶尖线速度 vtip = π D N 用 rps，单位 m/s；它才是剪切损伤的判据，
 *      功率密度只反映供能，两者不能互相替代（大桨低转速与小桨高转速可同功率）；
 *   ③ 本件只算**未通气**功率。通气后功率必然下降（Pg<P0），下降比例取决于
 *      气量/桨型，必须用厂商关联式或实测，本件不猜——需要通气功率时把本件输出
 *      作为 P0 交给上层乘通气修正系数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《化工原理》（天津大学版）
 *                         搅拌功率准数关联与《生物反应工程原理》第 4 章搅拌
 *                         功率/剪切环境；量纲按 SI 复核（kg·m²/s³ = W）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : rNp 0.3~5.0；rSpeedRpm ≥0；rDiaM >0；rRho >0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rNp       : REAL ｜ 功率准数 Np（六直叶圆盘涡轮约 5.0，斜叶桨约 1.3）
// [IN ] rRho      : REAL ｜ 液体密度 kg/m³（培养基约 1010）
// [IN ] rSpeedRpm : REAL ｜ 转速 r/min
// [IN ] rDiaM     : REAL ｜ 桨径 m
// [IN ] rVolumeM3 : REAL ｜ 罐内液量 m³（≤0 时不输出功率密度）
// [OUT] rPowerW   : REAL ｜ 未通气功率 W
// [OUT] rPowerPerM3: REAL ｜ 单位体积功率 W/m³（需给 rVolumeM3）
// [OUT] rTipSpeed : REAL ｜ 叶尖线速度 m/s
// [OUT] rTorqueNm : REAL ｜ 扭矩 N·m
// [OUT] bBad      : BOOL ｜ 入参非法
// [RET] 有效      : BOOL（= NOT bBad）
// 计算口径 / formula: P=Np*ρ*(rpm/60)³*D⁵；vtip=π*D*(rpm/60)；T=P/(2π*n)
// 调用示例 / usage:
//   // Np=5.0、ρ=1010、120 rpm、D=0.15 m、罐容 0.02 m³
//   bOk := FC_DL_PharmaBioAgitPowerCalc(rNp := 5.0, rRho := 1010.0, rSpeedRpm := 120.0,
//            rDiaM := 0.15, rVolumeM3 := 0.02, rPowerW => rP, rPowerPerM3 => rPv,
//            rTipSpeed => rV, rTorqueNm => rT, bBad => bB);
//   // n=2 rps → P=5*1010*8*7.59e-5≈3.07 W；vtip=π*0.15*2≈0.94 m/s；密度≈153 W/m³
// 扫描周期 / scan:  配方/转速变更或每次核算时调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioAgitPowerCalc : BOOL
VAR_INPUT
    rNp       : REAL;
    rRho      : REAL;
    rSpeedRpm : REAL;
    rDiaM     : REAL;
    rVolumeM3 : REAL;   // 罐内液量 m³（≤0 时不输出功率密度）
END_VAR
VAR_OUTPUT
    rPowerW    : REAL;
    rPowerPerM3: REAL;
    rTipSpeed  : REAL;
    rTorqueNm  : REAL;
    bBad       : BOOL;
END_VAR
VAR
    rN    : REAL;   // rps
    rD3   : REAL;
    rD5   : REAL;
END_VAR
VAR CONSTANT
    DL_PI     : REAL := 3.14159265;
    DL_SECMIN : REAL := 60.0;
END_VAR

FC_DL_PharmaBioAgitPowerCalc := FALSE;
rPowerW := 0.0; rPowerPerM3 := 0.0; rTipSpeed := 0.0; rTorqueNm := 0.0; bBad := FALSE;

// 段 1｜入参校验
IF (rNp <= 0.0) OR (rRho <= 0.0) OR (rDiaM <= 0.0) OR (rSpeedRpm < 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜转速归一：rpm → rps（这一步漏掉，功率放大 21.6 万倍）
rN := rSpeedRpm / DL_SECMIN;

// 段 3｜功率：Np*ρ*N³*D⁵（先算 D³*D²，减少逐次乘法误差累积）
rD3 := rDiaM * rDiaM * rDiaM;
rD5 := rD3 * rDiaM * rDiaM;
rPowerW := rNp * rRho * rN * rN * rN * rD5;

// 段 4｜叶尖线速度与扭矩
rTipSpeed := DL_PI * rDiaM * rN;
IF rN > 0.0 THEN
    rTorqueNm := rPowerW / (2.0 * DL_PI * rN);
ELSE
    rTorqueNm := 0.0;   // 静止：无扭矩（不是除零）
END_IF;

// 段 5｜功率密度（液量必须为正，否则无意义）
IF rVolumeM3 > 0.0 THEN
    rPowerPerM3 := rPowerW / rVolumeM3;
ELSE
    rPowerPerM3 := 0.0;
END_IF;

FC_DL_PharmaBioAgitPowerCalc := TRUE;
END_FUNCTION
