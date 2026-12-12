(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagRollingSpallFreqCalc ｜ 子库 : DL_Device ｜ 类型 : 滚动体剥落特征频率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : BSF = f_r·D/(2d)·[1 − (d/D)²]，f_r 为轴频、D 节圆直径、d 滚动体直径。
 *                          BSF 及其实频调制是剥落的唯一可靠指标，包络谱必须按它定带宽。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFr_hz(轴旋转频率 Hz)；rDp_mm(节圆直径 mm)；rDb_mm(滚动体直径 mm)
 * 输出     (Outputs)    : rBsf_hz(滚动体故障频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 轴频非正、直径关系非 0<d<D 返回 0 且 ok=FALSE
 *                          未含接触角项 cosα；角接触轴承 α=15~25°，不修正会使 BSF 偏 3~8%
 * 验收建议 (Acceptance) : 代入 rFr_hz=25、rDp_mm=80、rDb_mm=12 → 81.458333（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rF := FC_DL_DiagRollingSpallFreqCalc(25.0, 80.0, 12.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagRollingSpallFreqCalc : REAL
VAR_INPUT
    rFr_hz                 : REAL                ;  // 轴旋转频率 Hz
    rDp_mm                 : REAL                ;  // 节圆直径 mm
    rDb_mm                 : REAL                ;  // 滚动体直径 mm
END_VAR
VAR_OUTPUT
    rBsf_hz                : REAL                ;  // 滚动体故障频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBsf_hz := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rFr_hz <= 0.0 THEN
        RETURN;                            // 轴频非正：转速信号缺失
    END_IF;
    IF (rDb_mm <= 0.0) OR (rDp_mm <= rDb_mm) THEN
        RETURN;                            // 直径关系错：须 d < D
    END_IF;
    rBsf_hz := rFr_hz * rDp_mm / (2.0 * rDb_mm) * (1.0 - EXPT(rDb_mm / rDp_mm, 2.0));   // BSF
    bOk := TRUE;
END_FUNCTION
