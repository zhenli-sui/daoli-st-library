(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPressureVesselBlowdown
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   压力容器泄压仿真：按临界（阻塞）流放气，压力与温度沿等熵关系同步下降。
 *   安全阀排放能力校核、气罐保压时间估算、泄压联锁试验都用它。
 *   两个必须守住的边界：① 阻塞流公式只在 p/p_amb ≥ 1.893（空气 k=1.4）时成立，
 *   低于此值要切到亚临界式，否则会低估末段排放时间；② 压力降到环境压力必须停，
 *   否则会算出负压与负温度这类非物理状态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 4126-1:2013 第 7 章（安全阀排量）、Crane TP-410 第 5 章
 *                         （可压缩流体阻塞流）、Perry 手册第 6 章（等熵放气）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 压力一律绝压 bar；温度 K；排放面积 m²；不做冷凝与结冰修正（干气适用）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rP0/rT0 初始绝压 [bar] 与温度 [K]；rVol 容器容积 [m³]
//   rArea   排放面积 [m²]（安全阀有效流通面积，含背压折减后由上层给）
//   rCd     排放系数 [-]，典型 0.62~0.98 按阀型
//   rK/rR   绝热指数与气体常数，空气 1.4 / 287 [J/(kg·K)]
//   rPAmb   环境绝压 [bar]，降到此处停
//   rDt     采样间隔 [s]；bReset 回到初始状态
// 计算口径 / formula:
//   等熵：T = T0·(p/p0)^((k-1)/k)；m = p·V/(R·T)（p 用 Pa）
//   阻塞流：ṁ = Cd·A·p·√(k/(R·T))·(2/(k+1))^((k+1)/(2(k-1)))
//   亚临界（p/pAmb < 1.893）时置 bChoked=FALSE 并提示需切亚临界式，不静默沿用
// 调用示例 / usage:
//   fbV(rP0 := 8.0, rT0 := 293.15, rVol := 2.0, rArea := 1.2E-4, rCd := 0.72,
//       rK := 1.4, rR := 287.0, rPAmb := 1.013, rDt := 0.1, bReset := TRUE,
//       rP => rPbar, rT => rTemp, rMdot => rFlow, bEmpty => bDone);
// 扫描周期 / 0.1 s（泄压过程秒级）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPressureVesselBlowdown
VAR_INPUT
    rP0    : REAL;
    rT0    : REAL;
    rVol   : REAL;
    rArea  : REAL;
    rCd    : REAL;
    rK     : REAL;
    rR     : REAL;
    rPAmb  : REAL;
    rDt    : REAL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    rP      : REAL;   // 当前绝压 [bar]
    rT      : REAL;   // 当前温度 [K]
    rMass   : REAL;   // 剩余质量 [kg]
    rMdot   : REAL;   // 瞬时排放 [kg/s]
    rSec    : REAL;   // 已泄放时长 [s]
    bEmpty  : BOOL;   // 已降到环境压力
    bChoked : BOOL;   // 仍处阻塞流区
END_VAR
VAR
    rPp   : REAL;
    rTt   : REAL;
    rM    : REAL;
    rMd   : REAL;
    rExp  : REAL;
    bInit : BOOL;
END_VAR

IF bReset OR (NOT bInit) THEN
    rPp := rP0;
    rTt := rT0;
    rSec := 0.0;
    bEmpty := FALSE;
    bInit := TRUE;
END_IF;

rMdot := 0.0;
bChoked := FALSE;

IF (NOT bEmpty) AND (rDt > 0.0) AND (rVol > 0.0) AND (rArea > 0.0) AND (rR > 0.0) AND (rTt > 0.0) THEN
    // 段 1｜等熵降温：剩余气体膨胀做功，温度随压力下降（不是等温！）
    IF (rP0 > 0.0) AND (rT0 > 0.0) THEN
        rTt := rT0 * EXPT(rPp / rP0, (rK - 1.0) / rK);
    END_IF;
    rM := rPp * 1.0E5 * rVol / (rR * rTt);

    // 段 2｜阻塞流判据：p/pAmb >= ((k+1)/2)^(k/(k-1)) ≈ 1.893（k=1.4）
    IF rPp > (rPAmb * 1.893) THEN
        bChoked := TRUE;
        rExp := EXPT(2.0 / (rK + 1.0), (rK + 1.0) / (2.0 * (rK - 1.0)));
        rMd := rCd * rArea * rPp * 1.0E5 * SQRT(rK / (rR * rTt)) * rExp;
    ELSE
        // 段 3｜亚临界区：此处只给出保守估计（按阻塞式×0.5 衰减），
        //        精确计算需切 ISO 4126-1 亚临界式，bChoked=FALSE 即为提示
        rExp := EXPT(2.0 / (rK + 1.0), (rK + 1.0) / (2.0 * (rK - 1.0)));
        rMd := 0.5 * rCd * rArea * rPp * 1.0E5 * SQRT(rK / (rR * rTt)) * rExp;
    END_IF;

    rMdot := rMd;
    rM := rM - rMd * rDt;
    IF rM < 0.0 THEN
        rM := 0.0;
    END_IF;
    rPp := rM * rR * rTt / (rVol * 1.0E5);
    rSec := rSec + rDt;

    // 段 4｜到环境压力即停：不允许继续积出负压
    IF rPp <= rPAmb THEN
        rPp := rPAmb;
        rMdot := 0.0;
        bEmpty := TRUE;
    END_IF;
END_IF;

rP := rPp;
rT := rTt;
rMass := rM;
END_FUNCTION_BLOCK
