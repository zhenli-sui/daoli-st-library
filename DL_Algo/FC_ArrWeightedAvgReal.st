(*==============================================================================
 * 组件名称 (Component)  : FC_ArrWeightedAvgReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   计算加权平均数；权重总和不大于 0 时返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aVal           : ARRAY[0..63] OF REAL   数值数组
//   aWeight        : ARRAY[0..63] OF REAL   权重数组
//   iLen           : INT                    有效元素个数
// 计算口径 / formula: WAVG = SUM(v*w) / SUM(w)；权重和为 0 返回 0
// 调用示例 / usage:
//   rRet := FC_ArrWeightedAvgReal(aVal, aWeight, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrWeightedAvgReal : REAL
VAR_INPUT
    iLen : INT;   // 有效元素个数
END_VAR
VAR_IN_OUT
    aVal : ARRAY[0..63] OF REAL;   // 数值数组
    aWeight : ARRAY[0..63] OF REAL;   // 权重数组
END_VAR
VAR
    i : INT;
    rAcc : REAL;
    rAcc2 : REAL;
END_VAR
    FC_ArrWeightedAvgReal := 0.0;
    IF (iLen > 0) AND (iLen <= 64) THEN
        rAcc := 0.0;
        rAcc2 := 0.0;
        FOR i := 0 TO iLen - 1 DO
            rAcc := rAcc + aVal[i] * aWeight[i];
            rAcc2 := rAcc2 + aWeight[i];
        END_FOR;
        IF rAcc2 > 0.0 THEN
            FC_ArrWeightedAvgReal := rAcc / rAcc2;
        END_IF;
    END_IF;
END_FUNCTION
