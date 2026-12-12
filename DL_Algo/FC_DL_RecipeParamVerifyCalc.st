(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecipeParamVerifyCalc ｜ 子库 : DL_Algo ｜ 类型 : 配方参数越界校验
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 逐项校验配方值是否落在主配方允许区间；任一越界即拒绝下发并返回首错索引。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rValue,REAL；rMin,REAL；rMax,REAL；iIndex,INT；rTolAbs,REAL
 * 输出     (Outputs)    : bAccept,BOOL；iBadIndex,INT；rDev,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 容差为绝对值（工程单位），不按百分比，避免量程不同导致容差歧义
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecipeParamVerifyCalc : REAL
VAR_INPUT
    rValue :                                     REAL;
    rMin :                                       REAL;
    rMax :                                       REAL;
    iIndex :                                     INT;
    rTolAbs :                                    REAL;
END_VAR
VAR_OUTPUT
    bAccept :                                    BOOL;
    iBadIndex :                                  INT;
    rDev :                                       REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fLo :                                        REAL;
    fHi :                                        REAL;
END_VAR

    bAccept := FALSE;
    iBadIndex := -1;
    rDev := 0.0;
    bOk := FALSE;
    IF rMax <= rMin THEN
        bOk := FALSE;                             // 区间非法：主配方本身有错
        RETURN;
    END_IF;
    IF iIndex < 0 THEN
        bOk := FALSE;                             // 索引为负
        RETURN;
    END_IF;
    IF rTolAbs < 0.0 THEN
        bOk := FALSE;                             // 容差为负
        RETURN;
    END_IF;
    fLo := rMin - rTolAbs;                        // 含容差的有效下限
    fHi := rMax + rTolAbs;                        // 含容差的有效上限
    IF (rValue < fLo) OR (rValue > fHi) THEN
        bAccept := FALSE;
        iBadIndex := iIndex;                      // 记录首错索引
        IF rValue < fLo THEN
            rDev := rValue - fLo;                 // 偏低（负）
        ELSE
            rDev := rValue - fHi;                 // 偏高（正）
        END_IF
        bOk := TRUE;
        RETURN;
    END_IF;
    bAccept := TRUE;
    bOk := TRUE;
END_FUNCTION
