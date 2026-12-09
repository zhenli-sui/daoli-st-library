(*==============================================================================
 * 组件名称 (Component)  : FC_ArrCopyBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   带边界检查的字节块拷贝；任一边界越界返回 FALSE 且不写入。不支持重叠区间（重叠请用 FC_ArrMoveBytes）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aDst           : ARRAY[0..255] OF BYTE  目标缓冲
//   iDstOffset     : INT                    目标起始下标
//   aSrc           : ARRAY[0..255] OF BYTE  源缓冲
//   iSrcOffset     : INT                    源起始下标
//   iLen           : INT                    拷贝长度
// 计算口径 / formula: MEMCPY = 带边界检查的逐字节拷贝
// 调用示例 / usage:
//   bOk := FC_ArrCopyBytes(aDst, 1, aSrc, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrCopyBytes : BOOL
VAR_INPUT
    iDstOffset : INT;   // 目标起始下标
    iSrcOffset : INT;   // 源起始下标
    iLen : INT;   // 拷贝长度
END_VAR
VAR_IN_OUT
    aDst : ARRAY[0..255] OF BYTE;   // 目标缓冲
    aSrc : ARRAY[0..255] OF BYTE;   // 源缓冲
END_VAR
VAR
    i : INT;
END_VAR
    IF (iLen < 0) OR (iDstOffset < 0) OR (iSrcOffset < 0) OR (iLen > 256)
        OR (iDstOffset + iLen > 256) OR (iSrcOffset + iLen > 256) THEN
        FC_ArrCopyBytes := FALSE;
    ELSE
        FOR i := 0 TO iLen - 1 DO
            aDst[iDstOffset + i] := aSrc[iSrcOffset + i];
        END_FOR;
        FC_ArrCopyBytes := TRUE;
    END_IF;
END_FUNCTION
