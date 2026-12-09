(*==============================================================================
 * 组件名称 (Component)  : FC_ArrFillReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   填充定长单精度数组前 iLen 个元素；越界返回 FALSE 且不改动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aArr           : ARRAY[0..63] OF REAL   目标数组
//   iLen           : INT                    填充个数 0..64
//   rFillVal       : REAL                   填充值
// 计算口径 / formula: FILL = 逐元素赋值
// 调用示例 / usage:
//   bOk := FC_ArrFillReal(aArr, 1, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrFillReal : BOOL
VAR_INPUT
    iLen : INT;   // 填充个数 0..64
    rFillVal : REAL;   // 填充值
END_VAR
VAR_IN_OUT
    aArr : ARRAY[0..63] OF REAL;   // 目标数组
END_VAR
VAR
    i : INT;
END_VAR
    IF (iLen < 0) OR (iLen > 64) THEN
        FC_ArrFillReal := FALSE;
    ELSE
        FOR i := 0 TO iLen - 1 DO
            aArr[i] := rFillVal;
        END_FOR;
        FC_ArrFillReal := TRUE;
    END_IF;
END_FUNCTION
