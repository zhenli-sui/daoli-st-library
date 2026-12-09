(*==============================================================================
 * 组件名称 (Component)  : FC_HexPairToByte
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   两个十六进制字节拼为 0..255；自足实现，任一非法返回 -1。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   byHi           : BYTE                   高位十六进制字节
//   byLo           : BYTE                   低位十六进制字节
// 计算口径 / formula: HEXPAIR = hi*16 + lo；任一非法返回 -1
// 调用示例 / usage:
//   rRet := FC_HexPairToByte(16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_HexPairToByte : INT
VAR_INPUT
    byHi : BYTE;   // 高位十六进制字节
    byLo : BYTE;   // 低位十六进制字节
END_VAR
VAR
    i : INT;
    iN : INT;
    iM : INT;
END_VAR
    FC_HexPairToByte := -1;
    IF (byHi >= 16#30) AND (byHi <= 16#39) THEN
        iN := BYTE_TO_INT(byHi) - 48;
    ELSIF (byHi >= 16#41) AND (byHi <= 16#46) THEN
        iN := BYTE_TO_INT(byHi) - 55;
    ELSIF (byHi >= 16#61) AND (byHi <= 16#66) THEN
        iN := BYTE_TO_INT(byHi) - 87;
    ELSE
        iN := -1;
    END_IF;
    IF (byLo >= 16#30) AND (byLo <= 16#39) THEN
        iM := BYTE_TO_INT(byLo) - 48;
    ELSIF (byLo >= 16#41) AND (byLo <= 16#46) THEN
        iM := BYTE_TO_INT(byLo) - 55;
    ELSIF (byLo >= 16#61) AND (byLo <= 16#66) THEN
        iM := BYTE_TO_INT(byLo) - 87;
    ELSE
        iM := -1;
    END_IF;
    IF (iN >= 0) AND (iM >= 0) THEN
        FC_HexPairToByte := iN * 16 + iM;
    END_IF;
END_FUNCTION
