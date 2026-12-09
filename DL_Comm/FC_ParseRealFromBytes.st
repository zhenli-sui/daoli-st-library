(*==============================================================================
 * 组件名称 (Component)  : FC_ParseRealFromBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   从字节片段解析非负浮点数；支持小数点，遇非法字符或越界返回 FALSE。不支持符号与指数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..63] OF BYTE   字节缓冲
//   iStart         : INT                    起始下标
//   iLen           : INT                    解析长度
//   rOut           : REAL                   解析结果
// 计算口径 / formula: ATOF = 整数部分累加 + 小数部分按 10^k 归一
// 调用示例 / usage:
//   bOk := FC_ParseRealFromBytes(aBuf, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ParseRealFromBytes : BOOL
VAR_INPUT
    iStart : INT;   // 起始下标
    iLen : INT;   // 解析长度
END_VAR
VAR_OUTPUT
    rOut : REAL;   // 解析结果
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..63] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
    iM : INT;
    rAcc : REAL;
    rAcc2 : REAL;
    bFound : BOOL;
END_VAR
    rOut := 0.0;
    FC_ParseRealFromBytes := FALSE;
    IF (iLen > 0) AND (iStart >= 0) AND (iStart + iLen <= 64) THEN
        rAcc := 0.0;
        rAcc2 := 0.0;
        iM := 0;
        bFound := FALSE;
        FOR i := iStart TO iStart + iLen - 1 DO
            IF (aBuf[i] >= 16#30) AND (aBuf[i] <= 16#39) THEN
                IF iM = 0 THEN
                    rAcc := rAcc * 10.0 + INT_TO_REAL(BYTE_TO_INT(aBuf[i]) - 48);
                ELSE
                    rAcc2 := rAcc2 * 10.0 + INT_TO_REAL(BYTE_TO_INT(aBuf[i]) - 48);
                    iM := iM * 10;
                END_IF;
                bFound := TRUE;
            ELSIF (aBuf[i] = 16#2E) AND (iM = 0) THEN
                iM := 1;
            ELSE
                bFound := FALSE;
                EXIT;
            END_IF;
        END_FOR;
        IF bFound THEN
            IF iM > 1 THEN
                rOut := rAcc + rAcc2 / INT_TO_REAL(iM);
            ELSE
                rOut := rAcc;
            END_IF;
            FC_ParseRealFromBytes := TRUE;
        END_IF;
    END_IF;
END_FUNCTION
