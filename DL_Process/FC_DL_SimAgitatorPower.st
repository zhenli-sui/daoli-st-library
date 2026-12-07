(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAgitatorPower
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   搅拌器功率与选型核算：由桨型功率数 Np、转速、桨径算轴功率、单位体积功率、
 *   叶端线速度、雷诺数与混合时间。
 *   刻意不内置 Np–Re 关联式：Np 随桨型与 Re 区变化很大（层流区 Np=Kp/Re，湍流区
 *   才近似常数），硬编码某一条曲线会在搅拌不同物料时给出差一个数量级的功率。
 *   Np 由桨型手册或厂家选型表给出，本件只做量纲正确的合成。
 *   转速一律 rev/s（不是 r/min）：P=Np·ρ·n³·D⁵ 里 n 是每秒转数，用 rpm 会小 60³=216000 倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Rushton/Oldshue《Mixing in the Process Industries》第 3 章（功率数
 *                         与泵送能力）、HG/T 20569 搅拌设备选型规定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : n 用 rev/s；D、T 用 m；ρ 用 kg/m³；μ 用 Pa·s；Np 与 Nθ 由桨型手册提供
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rNp       功率数 [-]（桨型常数，湍流区典型 0.3~6）
//   rRho      密度 [kg/m³]；rN 转速 [rev/s]；rD 桨径 [m]
//   rMu       粘度 [Pa·s]（水 1e-3）；rTankD 罐内径 [m]
//   rVol      装料体积 [m³]；rMixNum 混合时间数 N·θ95 [-]（文献/厂家给，典型 5~40）
// 计算口径 / formula:
//   Re = ρ·n·D²/μ；P = Np·ρ·n³·D⁵ [W]；P/V = P/(1000·V) [kW/m³]
//   v_tip = π·D·n [m/s]；θ95 = Nθ/n [s]
//   分区：Re<10 层流，10~10000 过渡，>10000 湍流（仅分类，不改公式）
// 调用示例 / usage:
//   bOk := FC_DL_SimAgitatorPower(rNp := 5.5, rRho := 1100.0, rN := 3.0, rD := 0.4,
//           rMu := 0.05, rTankD := 1.2, rVol := 0.8, rMixNum := 6.0,
//           rPowerW => rP, rPowerPerM3 => rPv, rRe => rRe, rMixTimeS => rMix,
//           nRegime => nReg);
// 扫描周期 / 配方切换或转速变更时算
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimAgitatorPower : BOOL
VAR_INPUT
    rNp     : REAL;
    rRho    : REAL;
    rN      : REAL;
    rD      : REAL;
    rMu     : REAL;
    rTankD  : REAL;
    rVol    : REAL;
    rMixNum : REAL;
END_VAR
VAR_OUTPUT
    rRe         : REAL;   // 搅拌雷诺数
    rPowerW     : REAL;   // 轴功率 [W]
    rPowerPerM3 : REAL;   // 单位体积功率 [kW/m³]
    rTipSpeed   : REAL;   // 叶端线速度 [m/s]
    rMixTimeS   : REAL;   // 混合时间 θ95 [s]
    nRegime     : INT;    // 1=层流 2=过渡 3=湍流
    bValid      : BOOL;
END_VAR
VAR
    rP : REAL;
END_VAR

bValid := FALSE;
rRe := 0.0;
rPowerW := 0.0;
rPowerPerM3 := 0.0;
rTipSpeed := 0.0;
rMixTimeS := 0.0;
nRegime := 0;

IF (rRho > 0.0) AND (rN > 0.0) AND (rD > 0.0) AND (rNp > 0.0) THEN
    // 段 1｜雷诺数（μ 未给时按高粘度未知处理，只输出功率不判区）
    IF rMu > 0.0 THEN
        rRe := rRho * rN * rD * rD / rMu;
        IF rRe < 10.0 THEN
            nRegime := 1;
        ELSIF rRe < 10000.0 THEN
            nRegime := 2;
        ELSE
            nRegime := 3;
        END_IF;
    ELSE
        nRegime := 3;
    END_IF;

    // 段 2｜轴功率（n 必须是 rev/s）
    rP := rNp * rRho * rN * rN * rN * rD * rD * rD * rD * rD;
    rPowerW := rP;

    IF rVol > 0.0 THEN
        rPowerPerM3 := rP / 1000.0 / rVol;
    END_IF;

    rTipSpeed := 3.14159265 * rD * rN;

    IF rMixNum > 0.0 THEN
        rMixTimeS := rMixNum / rN;
    END_IF;

    // 段 3｜几何合理性提示：桨径不得大于罐径（否则功率数失效）
    IF (rTankD > 0.0) AND (rD > rTankD) THEN
        bValid := FALSE;
    ELSE
        bValid := TRUE;
    END_IF;
END_IF;

FC_DL_SimAgitatorPower := bValid;
END_FUNCTION
