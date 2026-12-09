(*==============================================================================
 * 组件名称 (Component)  : FC_WordsToDword_CDAB
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   两 WORD 按 CDAB（字交换）拼接 DWORD；Modbus 32 位量最常见的错字序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   wWord0         : WORD                   先入帧的字
//   wWord1         : WORD                   后入帧的字
// 计算口径 / formula: CDAB：先入帧的字放低 16 位（字交换）
// 调用示例 / usage:
//   DWORD := FC_WordsToDword_CDAB(16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_WordsToDword_CDAB : DWORD
VAR_INPUT
    wWord0 : WORD;   // 先入帧的字
    wWord1 : WORD;   // 后入帧的字
END_VAR
    FC_WordsToDword_CDAB := SHL(WORD_TO_DWORD(wWord1), 16) OR WORD_TO_DWORD(wWord0);
END_FUNCTION
