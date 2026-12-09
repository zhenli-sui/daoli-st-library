(*==============================================================================
 * 组件名称 (Component)  : FC_UnpackRealFromBytesBE
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   从 4 字节大端按 IEEE 754 真位模式读取 REAL；偏移越界 bOk=FALSE 返回 0.0。NaN/Inf 返
 *   回 0.0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  源字节缓冲
//   iOffset        : INT                    读取起始下标
//   bOk            : BOOL                   TRUE=读取成功
// 计算口径 / formula: 大端 4 字节按 IEEE754 位模式解码
// 调用示例 / usage:
//   REAL := FC_UnpackRealFromBytesBE(aBuf, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_UnpackRealFromBytesBE : REAL
VAR_INPUT
    iOffset : INT;   // 读取起始下标
END_VAR
VAR_OUTPUT
    bOk : BOOL;   // TRUE=读取成功
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 源字节缓冲
END_VAR
VAR
    bNeg : BOOL;
    iExp : INT;
    iPow : INT;
    diMant : DINT;
    rMant : REAL;
    rPow : REAL;
    dwBits : DWORD;
    i : INT;
END_VAR
    IF (iOffset < 0) OR (iOffset + 4 > 256) THEN
        bOk := FALSE;
        FC_UnpackRealFromBytesBE := 0.0;
    ELSE
        dwBits := DWORD#16#0;
        FOR i := 0 TO 3 DO
            dwBits := SHL(dwBits, 8) OR BYTE_TO_DWORD(aBuf[iOffset + i]);
        END_FOR;
        bOk := TRUE;
        IF dwBits = DWORD#16#0 THEN
            FC_UnpackRealFromBytesBE := 0.0;
        ELSE
            bNeg := (SHR(dwBits, 31) AND DWORD#16#1) <> DWORD#16#0;
            iExp := DWORD_TO_INT(SHR(dwBits, 23) AND DWORD#16#FF);
            diMant := DWORD_TO_DINT(dwBits AND DWORD#16#7FFFFF);
            IF iExp = 255 THEN
                FC_UnpackRealFromBytesBE := 0.0;
            ELSE
                IF iExp = 0 THEN
                    rMant := DINT_TO_REAL(diMant) / 8388608.0;
                    iPow := -126;
                ELSE
                    rMant := 1.0 + DINT_TO_REAL(diMant) / 8388608.0;
                    iPow := iExp - 127;
                END_IF;
                rPow := 1.0;
                IF iPow >= 0 THEN
                    FOR i := 1 TO iPow DO
                        rPow := rPow * 2.0;
                    END_FOR;
                ELSE
                    FOR i := 1 TO -iPow DO
                        rPow := rPow * 0.5;
                    END_FOR;
                END_IF;
                IF bNeg THEN
                    FC_UnpackRealFromBytesBE := -rMant * rPow;
                ELSE
                    FC_UnpackRealFromBytesBE := rMant * rPow;
                END_IF;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
