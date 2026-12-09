(*==============================================================================
 * 组件名称 (Component)  : FC_ParseDintFromBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   从字节片段解析十进制非负双整型；遇非数字或越界返回 FALSE。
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
//   diOut          : DINT                   解析结果
// 计算口径 / formula: ATOL = 自右向左按位权累加；遇非数字中断
// 调用示例 / usage:
//   bOk := FC_ParseDintFromBytes(aBuf, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ParseDintFromBytes : BOOL
VAR_INPUT
    iStart : INT;   // 起始下标
    iLen : INT;   // 解析长度
END_VAR
VAR_OUTPUT
    diOut : DINT;   // 解析结果
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..63] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
    iM : INT;
    diAcc : DINT;
END_VAR
    diOut := 0;
    FC_ParseDintFromBytes := FALSE;
    IF (iLen > 0) AND (iStart >= 0) AND (iStart + iLen <= 64) THEN
        diAcc := 0;
        iM := 1;
        FOR i := iStart + iLen - 1 TO iStart BY -1 DO
            IF (aBuf[i] >= 16#30) AND (aBuf[i] <= 16#39) THEN
                diAcc := diAcc + INT_TO_DINT(BYTE_TO_INT(aBuf[i]) - 48) * INT_TO_DINT(iM);
                iM := iM * 10;
            ELSE
                iM := 0;
                EXIT;
            END_IF;
        END_FOR;
        IF iM > 0 THEN
            diOut := diAcc;
            FC_ParseDintFromBytes := TRUE;
        END_IF;
    END_IF;
END_FUNCTION
