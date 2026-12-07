(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSecondOrderPlant
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   二阶欠阻尼过程对象仿真（ζ<1 时输出会过冲并振荡），用于压力波动、弹簧-质量、
 *   长管道液击、伺服机械谐振等"有明显超调"的对象。一阶对象永远给不出超调，
 *   拿它整定出来的增益放到真实二阶对象上必然振铃。
 *   积分用半隐式（辛）欧拉：先更新速度再更新位置。显式欧拉在无阻尼时每拍放大
 *   能量，几十拍就发散，看起来像"对象不稳定"，其实是数值格式的错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Ogata《Modern Control Engineering》第 5 章（二阶系统 ζ/ωn 与
 *                         超调量）、Hairer《Geometric Numerical Integration》第 1 章
 *                         （辛欧拉的能量行为）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : ωn·Δt ≤ 0.2 为推荐区，超 0.2 置 bStepWarn；|x| 超 rXMax 判发散并冻结
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rU     输入（目标量）；rGain 静态增益 K；rDt 采样间隔 [s]，须 >0
//   rWn    自然频率 ωn [rad/s]，须 >0；rZeta 阻尼比 ζ，>=0（1 为临界阻尼）
//   rX0/rV0 初始位置/速度；bReset 复位到初值
//   rXMax  发散判定门限（工程单位），超限冻结输出并置 bUnstable
// 计算口径 / formula:
//   a = ωn²·(K·u - x) - 2·ζ·ωn·v ；v += a·Δt ；x += v·Δt（半隐式）
//   超调量 Mp = exp(-π·ζ/√(1-ζ²))，本件不直接输出，由 ζ 反算即可
//   判稳：|x-K·u| ≤ 2%·|K·u| 且 |v| ≤ 1%·|K·u|·ωn
// 调用示例 / usage:
//   fbP(rU := rSp, rDt := 0.02, rGain := 1.0, rWn := 12.0, rZeta := 0.35,
//       rX0 := 0.0, rV0 := 0.0, rXMax := 1.0E4, bReset := FALSE,
//       rX => rPv, rV => rRate, bSettled => bOk, bUnstable => bDiv);
// 扫描周期 / 与 rDt 相同（典型 0.01~0.05 s）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimSecondOrderPlant
VAR_INPUT
    rU     : REAL;
    rDt    : REAL;
    rGain  : REAL;
    rWn    : REAL;
    rZeta  : REAL;
    rX0    : REAL;
    rV0    : REAL;
    rXMax  : REAL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    rX        : REAL;   // 位置/被控量
    rV        : REAL;   // 速度/变化率
    rOvershoot: REAL;   // 理论超调量百分比（ζ<1），ζ>=1 时为 0
    bSettled  : BOOL;
    bStepWarn : BOOL;   // ωn·Δt > 0.2，数值精度下降
    bUnstable : BOOL;   // 超门限，已冻结
END_VAR
VAR
    rAcc : REAL;
    rErr : REAL;
    rBand: REAL;
END_VAR

IF bReset THEN
    rX := rX0;
    rV := rV0;
    bUnstable := FALSE;
    bSettled := FALSE;
ELSE
    IF (rDt <= 0.0) OR (rWn <= 0.0) THEN
        bStepWarn := TRUE;
    ELSE
        // 段 1｜步长提示（不是错误，只提示精度）
        bStepWarn := (rWn * rDt) > 0.2;

        IF NOT bUnstable THEN
            // 段 2｜半隐式欧拉：先速度后位置，保持相空间面积
            rAcc := rWn * rWn * (rGain * rU - rX) - 2.0 * rZeta * rWn * rV;
            rV := rV + rAcc * rDt;
            rX := rX + rV * rDt;

            // 段 3｜发散门限：不夹紧输出（夹紧会掩盖模型错），改为冻结并置位
            IF (ABS(rX) > rXMax) OR (ABS(rV) > rXMax * rWn) THEN
                bUnstable := TRUE;
                rX := rXMax;
                rV := 0.0;
                bSettled := FALSE;
            END_IF;
        END_IF;

        // 段 4｜判稳与理论超调
        rErr := rX - rGain * rU;
        rBand := 0.02 * ABS(rGain * rU);
        IF rBand < 1.0E-6 THEN
            rBand := 1.0E-6;
        END_IF;
        bSettled := (ABS(rErr) <= rBand) AND (ABS(rV) <= 0.01 * ABS(rGain * rU) * rWn);

        IF (rZeta > 0.0) AND (rZeta < 1.0) THEN
            rOvershoot := 100.0 * EXP(0.0 - 3.14159265 * rZeta / SQRT(1.0 - rZeta * rZeta));
        ELSE
            rOvershoot := 0.0;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
