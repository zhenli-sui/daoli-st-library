(*==============================================================================
 * 组件名称 (Component)  : FC_PackIntToBytesBE
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   INT 大端写入 2 字节；偏移越界返回 FALSE 且不改动缓冲。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   iVal           : INT                    源 INT 值
//   aBuf           : ARRAY[0..255] OF BYTE  目标字节缓冲
//   iOffset        : INT                    写入起始下标
// 计算口径 / formula: 大端：高位字节先写入 aBuf[iOffset]
// 调用示例 / usage:
//   bOk := FC_PackIntToBytesBE(1, aBuf, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PackIntToBytesBE : BOOL
VAR_INPUT
    iVal : INT;   // 源 INT 值
    iOffset : INT;   // 写入起始下标
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 目标字节缓冲
END_VAR
VAR
    dwV : DWORD;
    i : INT;
END_VAR
    IF (iOffset < 0) OR (iOffset + 2 > 256) THEN
        FC_PackIntToBytesBE := FALSE;
    ELSE
        dwV := WORD_TO_DWORD(INT_TO_WORD(iVal));
        FOR i := 0 TO 1 DO
            aBuf[iOffset + i] := DWORD_TO_BYTE(SHR(dwV, 8 - i * 8) AND DWORD#16#FF);
        END_FOR;
        FC_PackIntToBytesBE := TRUE;
    END_IF;
END_FUNCTION
