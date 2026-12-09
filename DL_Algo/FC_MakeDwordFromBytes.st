(*==============================================================================
 * 组件名称 (Component)  : FC_MakeDwordFromBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   四字节拼接 DWORD，b3 为最高字节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   byB3           : BYTE                   最高字节 b3
//   byB2           : BYTE                   字节 b2
//   byB1           : BYTE                   字节 b1
//   byB0           : BYTE                   最低字节 b0
// 计算口径 / formula: MAKE32 = b3<<24 | b2<<16 | b1<<8 | b0
// 调用示例 / usage:
//   rRet := FC_MakeDwordFromBytes(16#01, 16#01, 16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_MakeDwordFromBytes : DWORD
VAR_INPUT
    byB3 : BYTE;   // 最高字节 b3
    byB2 : BYTE;   // 字节 b2
    byB1 : BYTE;   // 字节 b1
    byB0 : BYTE;   // 最低字节 b0
END_VAR
    FC_MakeDwordFromBytes := SHL(BYTE_TO_DWORD(byB3), 24)
        OR SHL(BYTE_TO_DWORD(byB2), 16)
        OR SHL(BYTE_TO_DWORD(byB1), 8)
        OR BYTE_TO_DWORD(byB0);
END_FUNCTION
