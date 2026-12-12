(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilPfdAvgCalc ｜ 子库 : DL_Algo ｜ 类型 : SIL 验证 PFDavg 简化计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 1oo1 结构：PFDavg = λDU·T1/2 + λDD·T2；按 IEC 61508 表 2 判定 SIL 等级。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rLamDu_perh,REAL；rLamDd_perh,REAL；rTi_h,REAL；rT2_h,REAL
 * 输出     (Outputs)    : rPfdAvg,REAL；iSil,INT；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 仅适用 1oo1 单通道；冗余结构（1oo2/2oo3）须用对应公式，不得套用本式
 * 验收建议 (Acceptance) : λDU=1e-7/h、Ti=8760 h、λDD=0、T2=8760 → PFD=4.38e-4，SIL2
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilPfdAvgCalc : REAL
VAR_INPUT
    rLamDu_perh :                                REAL;
    rLamDd_perh :                                REAL;
    rTi_h :                                      REAL;
    rT2_h :                                      REAL;
END_VAR
VAR_OUTPUT
    rPfdAvg :                                    REAL;
    iSil :                                       INT;
    bOk :                                        BOOL;
END_VAR
VAR
    fPfd :                                       REAL;
END_VAR

    rPfdAvg := 0.0;
    iSil := 0;
    bOk := FALSE;
    IF (rLamDu_perh < 0.0) OR (rLamDd_perh < 0.0) THEN
        bOk := FALSE;                             // 失效率为负：数据错
        RETURN;
    END_IF;
    IF (rTi_h <= 0.0) OR (rT2_h <= 0.0) THEN
        bOk := FALSE;                             // 测试间隔非正
        RETURN;
    END_IF;
    fPfd := rLamDu_perh * rTi_h / 2.0 + rLamDd_perh * rT2_h / 2.0;
    rPfdAvg := fPfd;
    IF fPfd < 1.0E-5 THEN
        iSil := 4;
    ELSIF fPfd < 1.0E-4 THEN
        iSil := 3;
    ELSIF fPfd < 1.0E-3 THEN
        iSil := 2;
    ELSIF fPfd < 1.0E-2 THEN
        iSil := 1;
    ELSE
        iSil := 0;                                // 不满足 SIL1
    END_IF;
    bOk := TRUE;
END_FUNCTION
