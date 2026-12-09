(*==============================================================================
 * 组件名称 (Component)  : FC_EmaStepReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   指数移动平均单步计算；周期数非正时返回上周期值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rInput         : REAL                   当前输入
//   rPrevEma       : REAL                   上周期 EMA
//   iPeriod        : INT                    周期数（须为正）
// 计算口径 / formula: EMA = k*x + (1-k)*prev，k = 2/(n+1)
// 调用示例 / usage:
//   rRet := FC_EmaStepReal(1.0, 1.0, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_EmaStepReal : REAL
VAR_INPUT
    rInput : REAL;   // 当前输入
    rPrevEma : REAL;   // 上周期 EMA
    iPeriod : INT;   // 周期数（须为正）
END_VAR
VAR
    i : INT;
    rK : REAL;
END_VAR
    IF iPeriod <= 0 THEN
        FC_EmaStepReal := rPrevEma;
    ELSE
        rK := 2.0 / (INT_TO_REAL(iPeriod) + 1.0);
        FC_EmaStepReal := rK * rInput + (1.0 - rK) * rPrevEma;
    END_IF;
END_FUNCTION
