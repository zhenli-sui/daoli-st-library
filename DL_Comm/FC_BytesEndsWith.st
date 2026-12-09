(*==============================================================================
 * 组件名称 (Component)  : FC_BytesEndsWith
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   判断字节缓冲是否以指定后缀结尾；长度非法返回 FALSE。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  字节缓冲
//   iBufLen        : INT                    缓冲有效长度
//   aSuffix        : ARRAY[0..63] OF BYTE   后缀字节
//   iSuffixLen     : INT                    后缀长度
// 计算口径 / formula: ENDSWITH = 比对尾部 n 个
// 调用示例 / usage:
//   bOk := FC_BytesEndsWith(aBuf, 1, aSuffix, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BytesEndsWith : BOOL
VAR_INPUT
    iBufLen : INT;   // 缓冲有效长度
    iSuffixLen : INT;   // 后缀长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 字节缓冲
    aSuffix : ARRAY[0..63] OF BYTE;   // 后缀字节
END_VAR
VAR
    i : INT;
    bFound : BOOL;
END_VAR
    FC_BytesEndsWith := FALSE;
    IF (iSuffixLen > 0) AND (iSuffixLen <= 64) AND (iBufLen >= iSuffixLen) AND (iBufLen <= 256) THEN
        bFound := TRUE;
        FOR i := 0 TO iSuffixLen - 1 DO
            IF aBuf[iBufLen - iSuffixLen + i] <> aSuffix[i] THEN
                bFound := FALSE;
                EXIT;
            END_IF;
        END_FOR;
        FC_BytesEndsWith := bFound;
    END_IF;
END_FUNCTION
