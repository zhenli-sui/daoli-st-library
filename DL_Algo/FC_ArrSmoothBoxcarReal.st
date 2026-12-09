(*==============================================================================
 * 组件名称 (Component)  : FC_ArrSmoothBoxcarReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Algo ｜ 桶 B1 基础与实时数据结构
 * 功能 (Function)       :
 *   滑动窗口均值平滑；窗口越界返回 FALSE，边界处按实际样本数归一化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aIn            : ARRAY[0..63] OF REAL   输入序列
//   aOut           : ARRAY[0..63] OF REAL   平滑输出
//   iLen           : INT                    有效元素个数
//   iWin           : INT                    窗口宽度 1..iLen
// 计算口径 / formula: BOXCAR = 窗口内均值，边界处按可用样本数归一
// 调用示例 / usage:
//   bOk := FC_ArrSmoothBoxcarReal(aIn, aOut, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ArrSmoothBoxcarReal : BOOL
VAR_INPUT
    iLen : INT;   // 有效元素个数
    iWin : INT;   // 窗口宽度 1..iLen
END_VAR
VAR_IN_OUT
    aIn : ARRAY[0..63] OF REAL;   // 输入序列
    aOut : ARRAY[0..63] OF REAL;   // 平滑输出
END_VAR
VAR
    i : INT;
    j : INT;
    iN : INT;
    iM : INT;
    rAcc : REAL;
END_VAR
    IF (iLen < 1) OR (iLen > 64) OR (iWin < 1) OR (iWin > iLen) THEN
        FC_ArrSmoothBoxcarReal := FALSE;
    ELSE
        FOR i := 0 TO iLen - 1 DO
            rAcc := 0.0;
            iN := 0;
            FOR j := 0 TO iWin - 1 DO
                iM := i - j;
                IF (iM >= 0) AND (iM < iLen) THEN
                    rAcc := rAcc + aIn[iM];
                    iN := iN + 1;
                END_IF;
            END_FOR;
            aOut[i] := rAcc / INT_TO_REAL(iN);
        END_FOR;
        FC_ArrSmoothBoxcarReal := TRUE;
    END_IF;
END_FUNCTION
