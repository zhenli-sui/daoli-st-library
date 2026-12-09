(*==============================================================================
 * 组件名称 (Component)  : FC_DerivativeFilterStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   带滤波的一阶微分单步计算；件内回写 rPrevIn 与 rPrevOut。采样周期或滤波时间常数非正时输出 0.0（不更新历
 *   史则噪声会被放大）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rIn            : REAL                   本周期输入
//   rPrevIn        : REAL                   上周期输入（件内更新）
//   rPrevOut       : REAL                   上周期微分输出（件内更新）
//   rTsSec         : REAL                   采样周期 s
//   rFilterTauSec  : REAL                   微分滤波时间常数 s
// 计算口径 / formula: raw = (x - x_prev)/Ts; y = a*raw + (1-a)*y_prev
// 调用示例 / usage:
//   REAL := FC_DerivativeFilterStep(1.0, rPrevIn, rPrevOut, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_DerivativeFilterStep : REAL
VAR_INPUT
    rIn : REAL;   // 本周期输入
    rTsSec : REAL;   // 采样周期 s
    rFilterTauSec : REAL;   // 微分滤波时间常数 s
END_VAR
VAR_IN_OUT
    rPrevIn : REAL;   // 上周期输入（件内更新）
    rPrevOut : REAL;   // 上周期微分输出（件内更新）
END_VAR
VAR
    rRaw : REAL;
    rA : REAL;
END_VAR
    IF (rTsSec <= 0.0) OR (rFilterTauSec <= 0.0) THEN
        FC_DerivativeFilterStep := 0.0;
    ELSE
        rRaw := (rIn - rPrevIn) / rTsSec;
        rA := rTsSec / (rFilterTauSec + rTsSec);
        FC_DerivativeFilterStep := rA * rRaw + (1.0 - rA) * rPrevOut;
    END_IF;
    rPrevIn := rIn;
    rPrevOut := FC_DerivativeFilterStep;
END_FUNCTION
