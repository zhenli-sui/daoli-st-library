(*==============================================================================
 * 组件名称 (Component)  : FC_SelectByIndexDint
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   安全索引查表取双整型值；索引越界返回替代值，绝不越界读数组。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DINT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iIdx           : INT                    索引 0..15
//   aVals          : ARRAY[0..15] OF DINT   查表数组
//   diFallback     : DINT                   越界时的替代值
// 计算口径 / formula: 索引在 0..15 内取值，否则返回替代值
// 调用示例 / usage:
//   DINT := FC_SelectByIndexDint(1, aVals, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SelectByIndexDint : DINT
VAR_INPUT
    iIdx : INT;   // 索引 0..15
    diFallback : DINT;   // 越界时的替代值
END_VAR
VAR_IN_OUT
    aVals : ARRAY[0..15] OF DINT;   // 查表数组
END_VAR
    IF (iIdx < 0) OR (iIdx > 15) THEN
        FC_SelectByIndexDint := diFallback;
    ELSE
        FC_SelectByIndexDint := aVals[iIdx];
    END_IF;
END_FUNCTION
