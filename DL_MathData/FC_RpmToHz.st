(*==============================================================================
 * 组件名称 (Component)  : FC_RpmToHz
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   转速与极对数换算同步频率；极对数为 0 时结果为 0.0（数学一致，不额外报错）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rRpm           : REAL                   转速 RPM
//   iPolePairs     : INT                    极对数
// 计算口径 / formula: f = n * p / 60
// 调用示例 / usage:
//   REAL := FC_RpmToHz(1.0, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RpmToHz : REAL
VAR_INPUT
    rRpm : REAL;   // 转速 RPM
    iPolePairs : INT;   // 极对数
END_VAR
    FC_RpmToHz := rRpm * INT_TO_REAL(iPolePairs) / 60.0;
END_FUNCTION
