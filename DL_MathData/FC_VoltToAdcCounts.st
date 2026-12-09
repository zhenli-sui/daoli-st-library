(*==============================================================================
 * 组件名称 (Component)  : FC_VoltToAdcCounts
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   电压转 ADC 计数值（四舍五入）；参考电压为 0 或满量程非正时返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DINT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVoltV         : REAL                   电压 V
//   diMaxCounts    : DINT                   满量程计数值
//   rVrefV         : REAL                   参考电压 V
//   bClamp         : BOOL                   TRUE=钳位到 0..maxCounts
// 计算口径 / formula: counts = ROUND(V / Vref * maxCounts)
// 调用示例 / usage:
//   DINT := FC_VoltToAdcCounts(1.0, 1, 1.0, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_VoltToAdcCounts : DINT
VAR_INPUT
    rVoltV : REAL;   // 电压 V
    diMaxCounts : DINT;   // 满量程计数值
    rVrefV : REAL;   // 参考电压 V
    bClamp : BOOL;   // TRUE=钳位到 0..maxCounts
END_VAR
    IF (diMaxCounts <= 0) OR (ABS(rVrefV) < 1.0E-9) THEN
        FC_VoltToAdcCounts := 0;
    ELSE
        FC_VoltToAdcCounts := REAL_TO_DINT(rVoltV / rVrefV * DINT_TO_REAL(diMaxCounts) + 0.5);
        IF bClamp THEN
            IF FC_VoltToAdcCounts < 0 THEN
                FC_VoltToAdcCounts := 0;
            ELSIF FC_VoltToAdcCounts > diMaxCounts THEN
                FC_VoltToAdcCounts := diMaxCounts;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
