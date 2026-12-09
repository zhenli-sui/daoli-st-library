(*==============================================================================
 * 组件名称 (Component)  : FC_PackRealToBytesBE
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   REAL 按 IEEE 754 真位模式大端写入 4 字节；偏移越界返回 FALSE。溢出/下溢编码为全 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVal           : REAL                   源浮点值
//   aBuf           : ARRAY[0..255] OF BYTE  目标字节缓冲
//   iOffset        : INT                    写入起始下标
// 计算口径 / formula: IEEE754 位模式大端写入 4 字节
// 调用示例 / usage:
//   bOk := FC_PackRealToBytesBE(1.0, aBuf, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PackRealToBytesBE : BOOL
VAR_INPUT
    rVal : REAL;   // 源浮点值
    iOffset : INT;   // 写入起始下标
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 目标字节缓冲
END_VAR
VAR
    bNeg : BOOL;
    rAbs : REAL;
    rNorm : REAL;
    iExp : INT;
    diMant : DINT;
    dwBits : DWORD;
    i : INT;
END_VAR
    IF (iOffset < 0) OR (iOffset + 4 > 256) THEN
        FC_PackRealToBytesBE := FALSE;
    ELSE
    IF rVal = 0.0 THEN
            dwBits := DWORD#16#0;
        ELSE
            bNeg := rVal < 0.0;
            rAbs := ABS(rVal);
            iExp := 0;
            rNorm := rAbs;
            IF rNorm >= 2.0 THEN
                FOR i := 1 TO 200 DO
                    IF rNorm < 2.0 THEN EXIT; END_IF;
                    rNorm := rNorm * 0.5;
                    iExp := iExp + 1;
                END_FOR;
            ELSIF rNorm < 1.0 THEN
                FOR i := 1 TO 200 DO
                    IF rNorm >= 1.0 THEN EXIT; END_IF;
                    rNorm := rNorm * 2.0;
                    iExp := iExp - 1;
                END_FOR;
            END_IF;
            diMant := REAL_TO_DINT((rNorm - 1.0) * 8388608.0 + 0.5);
            IF diMant > 8388607 THEN
                diMant := 0;
                iExp := iExp + 1;
            END_IF;
            IF (iExp + 127) > 254 THEN
                dwBits := DWORD#16#0;
            ELSIF (iExp + 127) < 1 THEN
                dwBits := DWORD#16#0;
            ELSE
                dwBits := SHL(DINT_TO_DWORD(iExp + 127), 23) OR DINT_TO_DWORD(diMant);
                IF bNeg THEN
                    dwBits := dwBits OR DWORD#16#80000000;
                END_IF;
            END_IF;
        END_IF;
        FOR i := 0 TO 3 DO
            aBuf[iOffset + i] := DWORD_TO_BYTE(SHR(dwBits, 24 - i * 8) AND DWORD#16#FF);
        END_FOR;
        FC_PackRealToBytesBE := TRUE;
    END_IF;
END_FUNCTION
