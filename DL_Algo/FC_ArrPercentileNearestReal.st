(*==============================================================================
 * 组件名称 (Component)  : FC_ArrPercentileNearestReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   计算最邻近百分位数；会原地排序数组，pct 越界时钳位到端值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aArr           : ARRAY[0..63] OF REAL   源数组（会被原地排序）
//   iLen           : INT                    有效元素个数
//   rPct           : REAL                   百分位 0.0..100.0
// 计算口径 / formula: NEAREST = 排序后取 round(pct/100*(n-1))
// 调用示例 / usage:
//   rRet := FC_ArrPercentileNearestReal(aArr, 1, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrPercentileNearestReal : REAL
VAR_INPUT
    iLen : INT;   // 有效元素个数
    rPct : REAL;   // 百分位 0.0..100.0
END_VAR
VAR_IN_OUT
    aArr : ARRAY[0..63] OF REAL;   // 源数组（会被原地排序）
END_VAR
VAR
    i : INT;
    j : INT;
    iN : INT;
    rTmp : REAL;
END_VAR
    FC_ArrPercentileNearestReal := 0.0;
    IF (iLen > 0) AND (iLen <= 64) THEN
        FOR i := 1 TO iLen - 1 DO
            rTmp := aArr[i];
            j := i - 1;
            WHILE (j >= 0) AND (aArr[j] > rTmp) DO
                aArr[j + 1] := aArr[j];
                j := j - 1;
            END_WHILE;
            aArr[j + 1] := rTmp;
        END_FOR;
        IF rPct <= 0.0 THEN
            FC_ArrPercentileNearestReal := aArr[0];
        ELSIF rPct >= 100.0 THEN
            FC_ArrPercentileNearestReal := aArr[iLen - 1];
        ELSE
            iN := REAL_TO_INT(rPct / 100.0 * INT_TO_REAL(iLen - 1) + 0.5);
            FC_ArrPercentileNearestReal := aArr[iN];
        END_IF;
    END_IF;
END_FUNCTION
