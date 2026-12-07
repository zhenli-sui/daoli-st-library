(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistZeroSeqDirectionalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（小电流接地选线）
 * 功能 (Function)       :
 *   中性点不接地／经消弧线圈接地系统的单相接地「选线」判据：比幅 + 比相。
 *   这类系统单相接地时三相电压仍基本对称，靠电压判不出是哪一条馈线，只有零序电流的
 *   「方向」能分：健全线路的零序电流是自身对地电容电流，超前零序电压约 90 度；
 *   故障线路汇集全网电容电流，方向相反（滞后约 90 度）。本件给出相对角度与候选判定。
 *   幅值门槛与角度门槛都可调，因为消弧线圈补偿后残流很小，固定门槛必然误判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 872 小电流接地系统单相接地
 *                         故障选线装置技术条件（比幅比相法、零序方向判据）、
 *                         GB/T 50064 交流电气装置的过电压保护和绝缘配合（消弧线圈补偿度）、
 *                         DL/T 620；公式与判据按公开定义自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 SIN/COS/ATAN2
 * 接口约定 (Contract)   : 相量以「幅值 + 相位(度)」给出，相位基准须全网一致（同一 GPS 对时）；
 *                         角度输出归一化到 -180..180，正值 = 零序电流超前零序电压；
 *                         本件只判单条馈线，选线需对全部馈线各调一次再排序（见调用示例）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   I0 = (Ia + Ib + Ic) / 3        三相同步采样相量的矢量和（相量以幅值+相位构造）
//   ang = atan2(Im(I0), Re(I0)) - phase(U0)，归一化到 -180..180
//   判据：|ang| >= angThr 且 |I0| >= i0Thr → 本线路为故障候选
//         （不接地系统 ang ≈ -90；经消弧线圈过补偿时 ang 变为 +90，故用绝对值判）
// 调用示例 / usage:
//   FC_DL_DistZeroSeqDirectionalCalc(rIaA := 12.4, rIaDeg := 0.0, rIbA := 12.6,
//       rIbDeg := 240.0, rIcA := 11.9, rIcDeg := 120.0, rU0V := 58.0, rU0Deg := 35.0,
//       rI0ThrA := 0.5, rAngThrDeg := 60.0, rI0A => rI0, rAngDeg => rAng,
//       bCandidate => bCand, nConfidence => nConf);
// 扫描周期 / 20 ms（故障选线要求一个周波内出结果；相量由 DFT 通道给出）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；需与录波数据回放比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistZeroSeqDirectionalCalc : REAL
VAR_INPUT
    rIaA        : REAL;  // A 相电流幅值 [A]
    rIaDeg      : REAL;  // A 相电流相位 [deg]
    rIbA        : REAL;
    rIbDeg      : REAL;
    rIcA        : REAL;
    rIcDeg      : REAL;
    rU0V        : REAL;  // 零序电压幅值 [V]（3U0 或 U0，与装置口径一致）
    rU0Deg      : REAL;  // 零序电压相位 [deg]
    rI0ThrA     : REAL;  // 零序电流启动门槛 [A]
    rAngThrDeg  : REAL;  // 方向门槛 [deg]，建议 60~75
END_VAR
VAR_OUTPUT
    rI0A        : REAL;  // 零序电流幅值 [A]
    rAngDeg     : REAL;  // 零序电流相对零序电压的角度 [deg]
    bCandidate  : BOOL;  // TRUE = 本线路符合故障线路方向特征
    nConfidence : INT;   // 0 无效 ｜ 1 弱 ｜ 2 中 ｜ 3 强（幅值+角度双裕度）
END_VAR
VAR CONSTANT
    DL_D2R  : REAL := 0.017453293;   // deg → rad
    DL_R2D  : REAL := 57.2957795;    // rad → deg
    DL_180  : REAL := 180.0;
    DL_360  : REAL := 360.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rIar, rIai, rIbr, rIbi, rIcr, rIci : REAL;
    rSr, rSi : REAL;
    rAng    : REAL;
    rRel    : REAL;
END_VAR

// 段 1｜预置
rI0A := 0.0;
rAngDeg := 0.0;
bCandidate := FALSE;
nConfidence := 0;

// 段 2｜三相电流相量分解并求和（除以 3 得零序，量纲不影响角度判据）
rIar := rIaA * COS(rIaDeg * DL_D2R);
rIai := rIaA * SIN(rIaDeg * DL_D2R);
rIbr := rIbA * COS(rIbDeg * DL_D2R);
rIbi := rIbA * SIN(rIbDeg * DL_D2R);
rIcr := rIcA * COS(rIcDeg * DL_D2R);
rIci := rIcA * SIN(rIcDeg * DL_D2R);
rSr := (rIar + rIbr + rIcr) / 3.0;
rSi := (rIai + rIbi + rIci) / 3.0;

// 段 3｜幅值与相对角度
rI0A := SQRT(rSr * rSr + rSi * rSi);
IF rI0A > DL_EPS THEN
    rAng := ATAN2(rSi, rSr) * DL_R2D;
    rRel := rAng - rU0Deg;
    // 归一化到 -180..180
    IF rRel > DL_180 THEN
        rRel := rRel - DL_360;
    ELSIF rRel < -DL_180 THEN
        rRel := rRel + DL_360;
    END_IF;
    rAngDeg := rRel;

    // 段 4｜方向 + 幅值双判（过补偿时方向翻转，故取绝对值）
    IF (ABS(rRel) >= rAngThrDeg) AND (rI0A >= rI0ThrA) THEN
        bCandidate := TRUE;
        IF (ABS(rRel) >= (rAngThrDeg + 15.0)) AND (rI0A >= (rI0ThrA * 3.0)) THEN
            nConfidence := 3;
        ELSIF (ABS(rRel) >= (rAngThrDeg + 5.0)) AND (rI0A >= (rI0ThrA * 1.5)) THEN
            nConfidence := 2;
        ELSE
            nConfidence := 1;
        END_IF;
    ELSE
        nConfidence := 0;
    END_IF;
ELSE
    rAngDeg := 0.0;
    nConfidence := 0;
END_IF;

FC_DL_DistZeroSeqDirectionalCalc := rI0A;
END_FUNCTION
