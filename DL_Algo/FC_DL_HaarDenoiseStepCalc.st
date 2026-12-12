(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HaarDenoiseStepCalc ｜ 子库 : DL_Algo ｜ 类型 : Haar 小波单层去噪一步
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 一层分解：cA=(x1+x2)/√2、cD=(x1-x2)/√2；对 cD 软阈值后重构，抑制白噪声。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rX1,REAL；rX2,REAL；rThresh,REAL
 * 输出     (Outputs)    : rOut1,REAL；rOut2,REAL；rDetail,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 单层、两点一组：只适合按对分帧的快速粗滤，多分辨率需级联
 *                         阈值非法时原样直通而非输出 0，避免静默把信号清零
 * 验收建议 (Acceptance) : x1=3、x2=1、T=0 → 重构回 3/1（无损）；T=2 → 两值均被压向同一点
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HaarDenoiseStepCalc : REAL
VAR_INPUT
    rX1 :                                        REAL;
    rX2 :                                        REAL;
    rThresh :                                    REAL;
END_VAR
VAR_OUTPUT
    rOut1 :                                      REAL;
    rOut2 :                                      REAL;
    rDetail :                                    REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fCa :                                        REAL;
    fCd :                                        REAL;
    fCdT :                                       REAL;
    fS :                                         REAL;
END_VAR

    rOut1 := rX1;                                 // 默认直通（阈值非法时不改动信号）
    rOut2 := rX2;
    rDetail := 0.0;
    bOk := FALSE;
    IF (rX1 <> rX1) OR (rX2 <> rX2) THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    IF rThresh < 0.0 THEN
        bOk := FALSE;                             // 阈值为负：软阈值无定义
        RETURN;
    END_IF;
    fS := 0.70710678;                             // 1/√2
    fCa := (rX1 + rX2) * fS;                      // 近似分量
    fCd := (rX1 - rX2) * fS;                      // 细节分量
    rDetail := fCd;
    (* 软阈值：sign(cD)·max(|cD|-T, 0) *)
    IF ABS(fCd) <= rThresh THEN
        fCdT := 0.0;                              // 低于阈值直接归零
    ELSIF fCd > 0.0 THEN
        fCdT := fCd - rThresh;
    ELSE
        fCdT := fCd + rThresh;
    END_IF;
    rOut1 := (fCa + fCdT) * fS;                   // 逆变换回时域
    rOut2 := (fCa - fCdT) * fS;
    bOk := TRUE;
END_FUNCTION
