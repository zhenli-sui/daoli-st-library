(*==============================================================================
 * 组件名称 (Component)  : FC_PiecewiseLinearReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   一维分段线性查表插值；断点表须升序，超出范围取端值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rX             : REAL                   查询点
//   aXs            : ARRAY[0..15] OF REAL   自变量断点表（须升序）
//   aYs            : ARRAY[0..15] OF REAL   因变量表
//   iPts           : INT                    断点个数 2..16
// 计算口径 / formula: PWLINEAR = 定位区间后线性插值；区间外取端值
// 调用示例 / usage:
//   rRet := FC_PiecewiseLinearReal(1.0, aXs, aYs, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PiecewiseLinearReal : REAL
VAR_INPUT
    rX : REAL;   // 查询点
    iPts : INT;   // 断点个数 2..16
END_VAR
VAR_IN_OUT
    aXs : ARRAY[0..15] OF REAL;   // 自变量断点表（须升序）
    aYs : ARRAY[0..15] OF REAL;   // 因变量表
END_VAR
VAR
    i : INT;
END_VAR
    FC_PiecewiseLinearReal := 0.0;
    IF (iPts >= 2) AND (iPts <= 16) THEN
        IF rX <= aXs[0] THEN
            FC_PiecewiseLinearReal := aYs[0];
        ELSIF rX >= aXs[iPts - 1] THEN
            FC_PiecewiseLinearReal := aYs[iPts - 1];
        ELSE
            FOR i := 0 TO iPts - 2 DO
                IF (rX >= aXs[i]) AND (rX <= aXs[i + 1]) THEN
                    IF ABS(aXs[i + 1] - aXs[i]) < 1.0E-9 THEN
                        FC_PiecewiseLinearReal := aYs[i];
                    ELSE
                        FC_PiecewiseLinearReal := aYs[i] + (rX - aXs[i]) * (aYs[i + 1] - aYs[i])
                            / (aXs[i + 1] - aXs[i]);
                    END_IF;
                    EXIT;
                END_IF;
            END_FOR;
        END_IF;
    END_IF;
END_FUNCTION
