(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimMixingTankCstr
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   连续搅拌罐（CSTR）动态仿真：液位与出口浓度同时演化，出流按 h 的平方根
 *   经阀门流出（阻力型出流）。加药、中和、配料工段的控制器调试都用它当对象。
 *   关键陷阱是单位：流量按 m³/h、时间按 s 时差一个 3600。少乘这个 3600 会让
 *   液位变化慢 3600 倍，现场表现为"控制器怎么调都跟不上"，极易误判为阀门故障。
 *   本件在入参注释与段内显式写出 /3600.0，不做隐含单位假设。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Fogler《Elements of Chemical Reaction Engineering》第 6 章（CSTR
 *                         物料衡算）、Seborg 第 5 章（液位对象积分特性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 流量单位一律 m³/h，罐容 m³，液位 m；rVol 由内部积分维护，复位时恢复 rV0
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rQin    进料流量 [m³/h]；rCin 进料浓度 [任意一致单位，如 g/L]
//   rKvOut  出流阀流量系数 [m³/(h·√m)]，出流 Q = Kv·√h
//   rArea   罐截面积 [m²]，须 >0；rDt 采样间隔 [s]，须 >0
//   rHMax   高高限 [m]，超限置 bOverflow（不夹紧，供联锁逻辑用）
//   rV0/rC0 初始持液量 [m³] 与初始浓度；bReset 复位
// 计算口径 / formula:
//   Qout = Kv·√h（h<=0 时 0）；V += (Qin-Qout)/3600·Δt；h = V/A
//   C += (Qin·Cin - Qout·C)/3600·Δt/V （V>1e-6 时才更新，防除零）
//   出口浓度按完全混合假设等于罐内浓度，不考虑短路与死区
// 调用示例 / usage:
//   fbT(rQin := rFlowIn, rCin := rConcIn, rKvOut := 4.5, rArea := 2.0,
//       rDt := 0.5, rHMax := 3.0, rV0 := 2.0, rC0 := 0.0, bReset := FALSE,
//       rH => rLevel, rC => rConcOut, rQout => rFlowOut, bOverflow => bHH);
// 扫描周期 / 0.5~1 s（液位对象慢，无需更快）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimMixingTankCstr
VAR_INPUT
    rQin   : REAL;
    rCin   : REAL;
    rKvOut : REAL;
    rArea  : REAL;
    rDt    : REAL;
    rHMax  : REAL;
    rV0    : REAL;
    rC0    : REAL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    rH       : REAL;   // 液位 [m]
    rC       : REAL;   // 罐内/出口浓度
    rV       : REAL;   // 持液量 [m³]
    rQout    : REAL;   // 出流 [m³/h]
    bOverflow: BOOL;   // 液位超高限
    bDry     : BOOL;   // 抽空（液位 <=0）
END_VAR
VAR
    rVol : REAL;
    rConc: REAL;
    rQo  : REAL;
END_VAR

IF bReset THEN
    rVol := rV0;
    rConc := rC0;
    rQo := 0.0;
ELSE
    IF (rDt > 0.0) AND (rArea > 0.0) THEN
        // 段 1｜出流：阻力型，液位为负时按 0 处理（不允许"负液位"倒吸）
        IF rVol > 0.0 THEN
            rQo := rKvOut * SQRT(rVol / rArea);
        ELSE
            rQo := 0.0;
        END_IF;

        // 段 2｜体积平衡（/3600 把 m³/h 换成 m³/s，漏乘即慢 3600 倍）
        rVol := rVol + (rQin - rQo) / 3600.0 * rDt;
        IF rVol < 0.0 THEN
            rVol := 0.0;
        END_IF;

        // 段 3｜浓度平衡：完全混合，出流带走的是罐内当前浓度
        IF rVol > 1.0E-6 THEN
            rConc := rConc + ((rQin * rCin - rQo * rConc) / 3600.0) * rDt / rVol;
        END_IF;
        IF rConc < 0.0 THEN
            rConc := 0.0;
        END_IF;
    END_IF;
END_IF;

rV := rVol;
rH := rVol / rArea;
rC := rConc;
rQout := rQo;
bDry := (rH <= 1.0E-6);
bOverflow := (rH > rHMax);
END_FUNCTION_BLOCK
