(*==============================================================================
 * 组件名称 (Component)  : FC_BytesSubIndexOf
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   子字节序列查找（strstr 字节版）；未找到或参数非法返回 -1。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aHay           : ARRAY[0..255] OF BYTE  主缓冲
//   iHayLen        : INT                    主缓冲有效长度
//   aNeedle        : ARRAY[0..63] OF BYTE   子序列
//   iNeedleLen     : INT                    子序列长度
//   iStartIdx      : INT                    起始下标
// 计算口径 / formula: SUBINDEXOF = 逐位置滑动窗口比对
// 调用示例 / usage:
//   rRet := FC_BytesSubIndexOf(aHay, 1, aNeedle, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BytesSubIndexOf : INT
VAR_INPUT
    iHayLen : INT;   // 主缓冲有效长度
    iNeedleLen : INT;   // 子序列长度
    iStartIdx : INT;   // 起始下标
END_VAR
VAR_IN_OUT
    aHay : ARRAY[0..255] OF BYTE;   // 主缓冲
    aNeedle : ARRAY[0..63] OF BYTE;   // 子序列
END_VAR
VAR
    i : INT;
    j : INT;
    bFound : BOOL;
END_VAR
    FC_BytesSubIndexOf := -1;
    IF (iNeedleLen > 0) AND (iNeedleLen <= 64) AND (iHayLen > 0) AND (iHayLen <= 256)
        AND (iStartIdx >= 0) AND (iStartIdx + iNeedleLen <= iHayLen) THEN
        FOR i := iStartIdx TO iHayLen - iNeedleLen DO
            bFound := TRUE;
            FOR j := 0 TO iNeedleLen - 1 DO
                IF aHay[i + j] <> aNeedle[j] THEN
                    bFound := FALSE;
                    EXIT;
                END_IF;
            END_FOR;
            IF bFound THEN
                FC_BytesSubIndexOf := i;
                EXIT;
            END_IF;
        END_FOR;
    END_IF;
END_FUNCTION
