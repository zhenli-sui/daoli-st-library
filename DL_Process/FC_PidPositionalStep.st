(*==============================================================================
 * 组件名称 (Component)  : FC_PidPositionalStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   位置式 PID 单步计算；件内回写积分项、上周期偏差与微分项。微分项带一阶滤波（rDerivFilterAlpha），抑制高
 *   频噪声。积分时间或微分时间为 0 表示禁用对应项。输出限幅但积分项不抗饱和，需配合 FC_PidAntiWindupBack
 *   Calc 使用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSp            : REAL                   设定值
//   rPv            : REAL                   测量值
//   rKp            : REAL                   比例增益
//   rTiSec         : REAL                   积分时间 s（0=禁用积分）
//   rTdSec         : REAL                   微分时间 s（0=禁用微分）
//   rTsSec         : REAL                   采样周期 s
//   rOutMin        : REAL                   输出下限
//   rOutMax        : REAL                   输出上限
//   rIntegral      : REAL                   积分累计（件内更新）
//   rPrevErr       : REAL                   上周期偏差（件内更新）
//   rPrevDeriv     : REAL                   上周期微分项（件内更新）
//   rDerivFilterAlpha : REAL                   微分滤波系数 0..1
// 计算口径 / formula: u = Kp*e + Σ(Kp*e*Ts/Ti) + Df；输出限幅
// 调用示例 / usage:
//   REAL := FC_PidPositionalStep(1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, rIntegral, rPrevErr, rPrevDeriv, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidPositionalStep : REAL
VAR_INPUT
    rSp : REAL;   // 设定值
    rPv : REAL;   // 测量值
    rKp : REAL;   // 比例增益
    rTiSec : REAL;   // 积分时间 s（0=禁用积分）
    rTdSec : REAL;   // 微分时间 s（0=禁用微分）
    rTsSec : REAL;   // 采样周期 s
    rOutMin : REAL;   // 输出下限
    rOutMax : REAL;   // 输出上限
    rDerivFilterAlpha : REAL;   // 微分滤波系数 0..1
END_VAR
VAR_IN_OUT
    rIntegral : REAL;   // 积分累计（件内更新）
    rPrevErr : REAL;   // 上周期偏差（件内更新）
    rPrevDeriv : REAL;   // 上周期微分项（件内更新）
END_VAR
VAR
    rErr : REAL;
    rP : REAL;
    rD : REAL;
    rD0 : REAL;
    rOut : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_PidPositionalStep := rOutMin;
    ELSE
        rErr := rSp - rPv;
        rP := rKp * rErr;
        IF rTiSec > 0.0 THEN
            rIntegral := rIntegral + rKp * rErr * rTsSec / rTiSec;
        END_IF;
        IF rTdSec > 0.0 THEN
            rD0 := rKp * rTdSec * (rErr - rPrevErr) / rTsSec;
            rD := rDerivFilterAlpha * rD0 + (1.0 - rDerivFilterAlpha) * rPrevDeriv;
        ELSE
            rD := 0.0;
        END_IF;
        rOut := rP + rIntegral + rD;
        IF rOut > rOutMax THEN
            rOut := rOutMax;
        ELSIF rOut < rOutMin THEN
            rOut := rOutMin;
        END_IF;
        FC_PidPositionalStep := rOut;
        rPrevErr := rErr;
        rPrevDeriv := rD;
    END_IF;
END_FUNCTION
