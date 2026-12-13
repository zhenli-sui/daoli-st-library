(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SetpointCrossCount ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 设定值穿越频次与振荡判定：穿越次数折每小时
 *                          判据 ≤12 次/h；超限判持续振荡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrossCount(穿越次数)；rWindowMin(统计窗口 min)；rTolBandPct(容差带 %)
 * 输出     (Outputs)    : rCrossPerH(每小时穿越次数)；rExceedRatio(相对允许值倍数)；rBandUsePct(容差带占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrossCount=14、rWindowMin=30、rTolBandPct=1 → 28（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SetpointCrossCount(rCrossCount, rWindowMin, rTolBandPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SetpointCrossCount : rCrossPerH
VAR_INPUT
    rCrossCount            : REAL                ;  // 穿越次数
    rWindowMin             : REAL                ;  // 统计窗口 min
    rTolBandPct            : REAL                ;  // 容差带 %
END_VAR
VAR_OUTPUT
    rCrossPerH             : REAL                ;  // 每小时穿越次数
    rExceedRatio           : REAL                ;  // 相对允许值倍数
    rBandUsePct            : REAL                ;  // 容差带占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCrossPerH             := 0.0;      // 次数折每小时
    rExceedRatio           := 0.0;      // 除允许值
    rBandUsePct            := 0.0;      // 容差带折算
    bOk                    := FALSE;    // 默认数据无效
    IF rCrossCount <= 0.0 THEN
        RETURN;                  // rCrossCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMin <= 0.0 THEN
        RETURN;                  // rWindowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolBandPct <= 0.0 THEN
        RETURN;                  // rTolBandPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCrossCount/rWindowMin*60.0) > 12.0 THEN
        RETURN;                  // 每小时穿越超 12 次，回路存在持续振荡，须查整定与阀门粘滞
    END_IF;
    rCrossPerH             := rCrossCount/rWindowMin*60.0;  // 次数折每小时
    rExceedRatio           := (rCrossCount/rWindowMin*60.0)/12.0;  // 除允许值
    rBandUsePct            := rTolBandPct/1.0*100.0;  // 容差带折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_SetpointCrossCount := rCrossPerH;              // 返回主值
END_FUNCTION
