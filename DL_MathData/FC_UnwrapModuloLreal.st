(*==============================================================================
 * 组件名称 (Component)  : FC_UnwrapModuloLreal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   模数回绕展开为连续位置坐标；周期为零时返回上周期展开值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 LREAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   lrCurrentMod   : LREAL                  当前模数读数
//   lrPrevMod      : LREAL                  上周期模数读数
//   lrPrevUnwrapped : LREAL                  上周期展开值
//   lrModSpan      : LREAL                  模数周期（非零）
// 计算口径 / formula: UNWRAP = prev + delta，delta 超过半周期则补偿一个周期
// 调用示例 / usage:
//   rRet := FC_UnwrapModuloLreal(1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_UnwrapModuloLreal : LREAL
VAR_INPUT
    lrCurrentMod : LREAL;   // 当前模数读数
    lrPrevMod : LREAL;   // 上周期模数读数
    lrPrevUnwrapped : LREAL;   // 上周期展开值
    lrModSpan : LREAL;   // 模数周期（非零）
END_VAR
VAR
    i : INT;
    lrDelta : LREAL;
END_VAR
    IF ABS(lrModSpan) < 1.0E-9 THEN
        FC_UnwrapModuloLreal := lrPrevUnwrapped;
    ELSE
        lrDelta := lrCurrentMod - lrPrevMod;
        IF lrDelta > lrModSpan / 2.0 THEN
            lrDelta := lrDelta - lrModSpan;
        ELSIF lrDelta < -lrModSpan / 2.0 THEN
            lrDelta := lrDelta + lrModSpan;
        END_IF;
        FC_UnwrapModuloLreal := lrPrevUnwrapped + lrDelta;
    END_IF;
END_FUNCTION
