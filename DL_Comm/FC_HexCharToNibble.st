(*==============================================================================
 * 组件名称 (Component)  : FC_HexCharToNibble
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   单个十六进制字节转 0..15；非法字符返回 -1。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   byCh           : BYTE                   十六进制 ASCII 字节
// 计算口径 / formula: HEX2NIB = 数字减48 / 大写减55 / 小写减87；非法返回 -1
// 调用示例 / usage:
//   rRet := FC_HexCharToNibble(16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_HexCharToNibble : INT
VAR_INPUT
    byCh : BYTE;   // 十六进制 ASCII 字节
END_VAR
    IF (byCh >= 16#30) AND (byCh <= 16#39) THEN
        FC_HexCharToNibble := BYTE_TO_INT(byCh) - 48;
    ELSIF (byCh >= 16#41) AND (byCh <= 16#46) THEN
        FC_HexCharToNibble := BYTE_TO_INT(byCh) - 55;
    ELSIF (byCh >= 16#61) AND (byCh <= 16#66) THEN
        FC_HexCharToNibble := BYTE_TO_INT(byCh) - 87;
    ELSE
        FC_HexCharToNibble := -1;
    END_IF;
END_FUNCTION
