(*==============================================================================
 * 组件名称 (Component)  : FC_PackBoolArrToWord
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   布尔数组打包为 WORD；iCount 越界返回全 0（防数组越界读）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 WORD
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBools         : ARRAY[0..15] OF BOOL   源布尔数组
//   iCount         : INT                    有效路数 0..16
// 计算口径 / formula: bit i = aBools[i]，i < iCount
// 调用示例 / usage:
//   WORD := FC_PackBoolArrToWord(aBools, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PackBoolArrToWord : WORD
VAR_INPUT
    iCount : INT;   // 有效路数 0..16
END_VAR
VAR_IN_OUT
    aBools : ARRAY[0..15] OF BOOL;   // 源布尔数组
END_VAR
VAR
    wOut : WORD;
    i : INT;
END_VAR
    wOut := WORD#16#0;
    IF (iCount < 0) OR (iCount > 16) THEN
        FC_PackBoolArrToWord := WORD#16#0;
    ELSE
        FOR i := 0 TO iCount - 1 DO
            IF aBools[i] THEN wOut := wOut OR SHL(WORD#16#1, i); END_IF;
        END_FOR;
        FC_PackBoolArrToWord := wOut;
    END_IF;
END_FUNCTION
