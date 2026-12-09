(*==============================================================================
 * 组件名称 (Component)  : FC_ArrMoveBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   支持重叠区间的字节块搬移；按目标与源相对位置选拷贝方向。边界越界返回 FALSE。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  字节缓冲
//   iDstIdx        : INT                    目标起始下标
//   iSrcIdx        : INT                    源起始下标
//   iLen           : INT                    搬移长度
// 计算口径 / formula: MEMMOVE = 按方向选正序/倒序拷贝以支持重叠
// 调用示例 / usage:
//   bOk := FC_ArrMoveBytes(aBuf, 1, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrMoveBytes : BOOL
VAR_INPUT
    iDstIdx : INT;   // 目标起始下标
    iSrcIdx : INT;   // 源起始下标
    iLen : INT;   // 搬移长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
END_VAR
    IF (iLen < 0) OR (iDstIdx < 0) OR (iSrcIdx < 0) OR (iLen > 256)
        OR (iDstIdx + iLen > 256) OR (iSrcIdx + iLen > 256) THEN
        FC_ArrMoveBytes := FALSE;
    ELSIF iDstIdx < iSrcIdx THEN
        FOR i := 0 TO iLen - 1 DO
            aBuf[iDstIdx + i] := aBuf[iSrcIdx + i];
        END_FOR;
    ELSIF iDstIdx > iSrcIdx THEN
        FOR i := iLen - 1 TO 0 BY -1 DO
            aBuf[iDstIdx + i] := aBuf[iSrcIdx + i];
        END_FOR;
    END_IF;
    FC_ArrMoveBytes := TRUE;
END_FUNCTION
