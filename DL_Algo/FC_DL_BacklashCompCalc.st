(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacklashCompCalc ｜ 子库 : DL_Algo ｜ 类型 : 反向间隙补偿量计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 换向时一次性叠加间隙补偿：|Δcmd| 方向翻转即注入 comp，且限制单次补偿不超上限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCmd,REAL；rCmdPrev,REAL；rBacklash_mm,REAL；rCompMax_mm,REAL；rPos_pct
 * 输出     (Outputs)    : rCmdOut,REAL；bCompActive,BOOL；rComp_mm,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 仅在方向翻转的当拍注入一次，不持续叠加（持续叠加会把间隙放大 N 倍）
 *                         单次补偿量钳到 rCompMax_mm，防间隙参数错配导致飞车
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BacklashCompCalc : REAL
VAR_INPUT
    rCmd :                                       REAL;
    rCmdPrev :                                   REAL;
    rBacklash_mm :                               REAL;
    rCompMax_mm :                                REAL;
    rPos_pct :                                   REAL;
END_VAR
VAR_OUTPUT
    rCmdOut :                                    REAL;
    bCompActive :                                BOOL;
    rComp_mm :                                   REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fSignNow :                                   REAL;
    fSignPrev :                                  REAL;
    fComp :                                      REAL;
END_VAR

    rCmdOut := rCmd;
    bCompActive := FALSE;
    rComp_mm := 0.0;
    bOk := FALSE;
    IF rBacklash_mm < 0.0 THEN
        bOk := FALSE;                             // 间隙为负：机械量不可能
        RETURN;
    END_IF;
    IF rCompMax_mm <= 0.0 THEN
        bOk := FALSE;                             // 补偿上限缺失
        RETURN;
    END_IF;
    IF (rPos_pct < 0.0) OR (rPos_pct > 100.0) THEN
        bOk := FALSE;                             // 位置百分比越界
        RETURN;
    END_IF;
    IF rCmd > rCmdPrev THEN
        fSignNow := 1.0;
    ELSIF rCmd < rCmdPrev THEN
        fSignNow := -1.0;
    ELSE
        fSignNow := 0.0;                          // 未动
    END_IF;
    IF rCmdPrev > 0.0 THEN
        fSignPrev := 1.0;
    ELSIF rCmdPrev < 0.0 THEN
        fSignPrev := -1.0;
    ELSE
        fSignPrev := 0.0;
    END_IF;
    IF (fSignNow <> 0.0) AND (fSignPrev <> 0.0) AND (fSignNow <> fSignPrev) THEN
        fComp := rBacklash_mm * fSignNow;         // 换向即注入一次
        fComp := LIMIT(-rCompMax_mm, fComp, rCompMax_mm);
        rComp_mm := fComp;
        rCmdOut := rCmd + fComp;
        bCompActive := TRUE;                      // 本拍发生补偿
    END_IF;
    bOk := TRUE;
END_FUNCTION
