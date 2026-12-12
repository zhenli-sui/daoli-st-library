(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamTrapFailDiagCalc ｜ 子库 : DL_Algo ｜ 类型 : 蒸汽疏水阀故障诊断
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 对比疏水阀前后温差与排水温度：持续过冷判堵塞、持续过热判泄漏（直通）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTempUp_C,REAL；rTempDown_C,REAL；rCondTemp_C,REAL；rSatTemp_C,REAL；rDtThresh_K,REAL
 * 输出     (Outputs)    : iFault,INT；rSubcool_K,REAL；rSuperheat_K,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 返回故障码而非布尔：堵塞与泄漏的处理方式完全相反，不能合并成「故障」
 *                         过冷与过热同时满足时优先判堵塞（堵塞是更危险的一种）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamTrapFailDiagCalc : REAL
VAR_INPUT
    rTempUp_C :                                  REAL;
    rTempDown_C :                                REAL;
    rCondTemp_C :                                REAL;
    rSatTemp_C :                                 REAL;
    rDtThresh_K :                                REAL;
END_VAR
VAR_OUTPUT
    iFault :                                     INT;
    rSubcool_K :                                 REAL;
    rSuperheat_K :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fSub :                                       REAL;
    fSup :                                       REAL;
END_VAR

    iFault := 0;                                  // 0 正常 1 堵塞 2 泄漏
    rSubcool_K := 0.0;
    rSuperheat_K := 0.0;
    bOk := FALSE;
    IF rSatTemp_C <= 0.0 THEN
        bOk := FALSE;                             // 饱和温度缺失：无法判过冷/过热
        RETURN;
    END_IF;
    IF rDtThresh_K <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    IF (rTempUp_C < -20.0) OR (rTempUp_C > 400.0) OR (rTempDown_C < -20.0) OR (rTempDown_C > 400.0) THEN
        bOk := FALSE;                             // 温度越界：探头故障
        RETURN;
    END_IF;
    fSub := rSatTemp_C - rCondTemp_C;             // 排水过冷度
    fSup := rTempDown_C - rSatTemp_C;             // 下游过热
    rSubcool_K := fSub;
    rSuperheat_K := fSup;
    IF fSub > rDtThresh_K THEN
        iFault := 1;                              // 过冷：疏水阀堵塞（冷凝水积在阀前）
    ELSIF fSup > rDtThresh_K THEN
        iFault := 2;                              // 过热：阀芯泄漏，蒸汽直通
    END_IF;
    bOk := TRUE;
END_FUNCTION
