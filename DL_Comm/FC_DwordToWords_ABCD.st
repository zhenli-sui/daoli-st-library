(*==============================================================================
 * 组件名称 (Component)  : FC_DwordToWords_ABCD
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   DWORD 拆分为 ABCD 两 WORD；恒返回 TRUE（无失败分支），供调用方链式判断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwVal          : DWORD                  源 32 位值
//   wHigh          : WORD                   高字（先入帧）
//   wLow           : WORD                   低字（后入帧）
// 计算口径 / formula: wHigh = dw[31..16]，wLow = dw[15..0]
// 调用示例 / usage:
//   bOk := FC_DwordToWords_ABCD(16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_DwordToWords_ABCD : BOOL
VAR_INPUT
    dwVal : DWORD;   // 源 32 位值
END_VAR
VAR_OUTPUT
    wHigh : WORD;   // 高字（先入帧）
    wLow : WORD;   // 低字（后入帧）
END_VAR
    wHigh := DWORD_TO_WORD(SHR(dwVal, 16) AND DWORD#16#FFFF);
    wLow := DWORD_TO_WORD(dwVal AND DWORD#16#FFFF);
    FC_DwordToWords_ABCD := TRUE;
END_FUNCTION
