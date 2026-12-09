(*==============================================================================
 * 组件名称 (Component)  : FC_HmsToSecDint
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   时分秒转总秒数；不校验分秒越界（允许 90 分钟这类进位输入）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DINT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iHours         : INT                    小时
//   iMins          : INT                    分钟
//   iSecs          : INT                    秒
// 计算口径 / formula: sec = h*3600 + m*60 + s
// 调用示例 / usage:
//   DINT := FC_HmsToSecDint(1, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_HmsToSecDint : DINT
VAR_INPUT
    iHours : INT;   // 小时
    iMins : INT;   // 分钟
    iSecs : INT;   // 秒
END_VAR
    FC_HmsToSecDint := INT_TO_DINT(iHours) * 3600
                       + INT_TO_DINT(iMins) * 60
                       + INT_TO_DINT(iSecs);
END_FUNCTION
