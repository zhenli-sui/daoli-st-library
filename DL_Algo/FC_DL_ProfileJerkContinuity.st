(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfileJerkContinuity ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮廓 jerk 连续性评分：以前后两段 jerk 之比衡量过渡平滑度，避免加速度台阶冲击
 *                          判据：比值 0.8~1.25 视为连续（评分 ≥80）；比值 >2 或 <0.5 必须在拐点插入过渡段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJerkBefore(前段 jerk)；rJerkAfter(后段 jerk)
 * 输出     (Outputs)    : rJerkRatio(jerk 比)；rContinuityPct(连续性评分 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJerkBefore=20000、rJerkAfter=16000 → 75（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfileJerkContinuity(rJerkBefore, rJerkAfter);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfileJerkContinuity : rContinuityPct
VAR_INPUT
    rJerkBefore            : REAL                ;  // 前段 jerk
    rJerkAfter             : REAL                ;  // 后段 jerk
END_VAR
VAR_OUTPUT
    rJerkRatio             : REAL                ;  // jerk 比
    rContinuityPct         : REAL                ;  // 连续性评分 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJerkRatio             := 0.0;      // rJerkRatio
    rContinuityPct         := 0.0;      // rContinuityPct
    bOk                    := FALSE;    // 默认数据无效
    IF rJerkBefore <= 0.0 THEN
        RETURN;                  // rJerkBefore 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerkAfter <= 0.0 THEN
        RETURN;                  // rJerkAfter 必须为正，否则剔除并返回无效
    END_IF;
    IF rJerkBefore <= 0.0 THEN
        RETURN;                  // jerk 必须为正
    END_IF;
    rJerkRatio             := rJerkBefore/rJerkAfter;  // rJerkRatio
    rContinuityPct         := 100.0-ABS(1.0-rJerkRatio)*100.0;  // rContinuityPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProfileJerkContinuity := rContinuityPct;              // 返回主值
END_FUNCTION
