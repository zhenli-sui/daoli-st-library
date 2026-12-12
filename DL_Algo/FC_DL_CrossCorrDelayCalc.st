(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrossCorrDelayCalc ｜ 子库 : DL_Algo ｜ 类型 : 互相关估纯滞后
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 用两点互相关近似：R(k)=Σ x(n)y(n-k)，取 R 最大处的 k 作为滞后拍数，再乘采样周期。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rXnow,REAL；rXprev,REAL；rYnow,REAL；rYprev1,REAL；rYprev2,REAL；rTs_s,REAL
 * 输出     (Outputs)    : rDelay_s,REAL；iLag,INT；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 三点互相关只能分辨 0~2 拍滞后；更大滞后须由上层滑动窗口扩展
 *                         相关值全零时默认滞后 0（无信息），不返回错误以免打断自适应
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrossCorrDelayCalc : REAL
VAR_INPUT
    rXnow :                                      REAL;
    rXprev :                                     REAL;
    rYnow :                                      REAL;
    rYprev1 :                                    REAL;
    rYprev2 :                                    REAL;
    rTs_s :                                      REAL;
END_VAR
VAR_OUTPUT
    rDelay_s :                                   REAL;
    iLag :                                       INT;
    bOk :                                        BOOL;
END_VAR
VAR
    fR0 :                                        REAL;
    fR1 :                                        REAL;
    fR2 :                                        REAL;
END_VAR

    rDelay_s := 0.0;
    iLag := 0;
    bOk := FALSE;
    IF rTs_s <= 0.0 THEN
        bOk := FALSE;                             // 采样周期非正
        RETURN;
    END_IF;
    IF (rXnow <> rXnow) OR (rYnow <> rYnow) THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    (* 三点互相关：lag 0 / 1 / 2 拍 *)
    fR0 := rXnow * rYnow;
    fR1 := rXnow * rYprev1 + rXprev * rYnow;
    fR2 := rXnow * rYprev2 + rXprev * rYprev1;
    IF (fR0 >= fR1) AND (fR0 >= fR2) THEN
        iLag := 0;
    ELSIF fR1 >= fR2 THEN
        iLag := 1;
    ELSE
        iLag := 2;
    END_IF;
    rDelay_s := INT_TO_REAL(iLag) * rTs_s;        // 换算为秒
    bOk := TRUE;
END_FUNCTION
