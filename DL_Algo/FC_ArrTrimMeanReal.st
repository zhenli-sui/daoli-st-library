(*==============================================================================
 * 组件名称 (Component)  : FC_ArrTrimMeanReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   去极值截尾均值；会原地排序数组。剔除后无剩余元素时返回默认值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aArr           : ARRAY[0..63] OF REAL   源数组（会被原地排序）
//   iLen           : INT                    有效元素个数
//   iTrimCount     : INT                    两端各剔除个数
//   rDefault       : REAL                   无法计算时的默认值
// 计算口径 / formula: TRIMMEAN = 排序后去两端各 k 个再求均值
// 调用示例 / usage:
//   rRet := FC_ArrTrimMeanReal(aArr, 1, 1, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrTrimMeanReal : REAL
VAR_INPUT
    iLen : INT;   // 有效元素个数
    iTrimCount : INT;   // 两端各剔除个数
    rDefault : REAL;   // 无法计算时的默认值
END_VAR
VAR_IN_OUT
    aArr : ARRAY[0..63] OF REAL;   // 源数组（会被原地排序）
END_VAR
VAR
    i : INT;
    j : INT;
    rAcc : REAL;
    rTmp : REAL;
END_VAR
    FC_ArrTrimMeanReal := rDefault;
    IF (iLen > 0) AND (iLen <= 64) AND (iTrimCount >= 0) AND (2 * iTrimCount < iLen) THEN
        FOR i := 1 TO iLen - 1 DO
            rTmp := aArr[i];
            j := i - 1;
            WHILE (j >= 0) AND (aArr[j] > rTmp) DO
                aArr[j + 1] := aArr[j];
                j := j - 1;
            END_WHILE;
            aArr[j + 1] := rTmp;
        END_FOR;
        rAcc := 0.0;
        FOR i := iTrimCount TO iLen - 1 - iTrimCount DO
            rAcc := rAcc + aArr[i];
        END_FOR;
        FC_ArrTrimMeanReal := rAcc / INT_TO_REAL(iLen - 2 * iTrimCount);
    END_IF;
END_FUNCTION
