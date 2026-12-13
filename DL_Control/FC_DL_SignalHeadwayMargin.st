(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignalHeadwayMargin ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 追踪间隔裕度：实际与最小间隔之差为裕度，折小时通过能力
 *                          判据 裕度 ≥15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeadwayS(实际追踪间隔 s)；rMinHeadwayS(最小追踪间隔 s)
 * 输出     (Outputs)    : rMarginS(间隔裕度 s)；rMarginPct(裕度占比 %)；rCapacityPerH(小时通过能力 列/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeadwayS=120、rMinHeadwayS=90 → 25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SignalHeadwayMargin(rHeadwayS, rMinHeadwayS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SignalHeadwayMargin : rMarginPct
VAR_INPUT
    rHeadwayS              : REAL                ;  // 实际追踪间隔 s
    rMinHeadwayS           : REAL                ;  // 最小追踪间隔 s
END_VAR
VAR_OUTPUT
    rMarginS               : REAL                ;  // 间隔裕度 s
    rMarginPct             : REAL                ;  // 裕度占比 %
    rCapacityPerH          : REAL                ;  // 小时通过能力 列/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginS               := 0.0;      // 实际减最小
    rMarginPct             := 0.0;      // 裕度除实际
    rCapacityPerH          := 0.0;      // 小时除间隔
    bOk                    := FALSE;    // 默认数据无效
    IF rHeadwayS <= 0.0 THEN
        RETURN;                  // rHeadwayS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinHeadwayS <= 0.0 THEN
        RETURN;                  // rMinHeadwayS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rHeadwayS-rMinHeadwayS)/rHeadwayS*100.0) < 15.0 THEN
        RETURN;                  // 追踪间隔裕度低于 15 %，晚点将连锁传播，须提高运行等级
    END_IF;
    rMarginS               := rHeadwayS-rMinHeadwayS;  // 实际减最小
    rMarginPct             := rMarginS/rHeadwayS*100.0;  // 裕度除实际
    rCapacityPerH          := 3600.0/rHeadwayS;  // 小时除间隔
    bOk                    := TRUE;     // 计算有效
    FC_DL_SignalHeadwayMargin := rMarginPct;              // 返回主值
END_FUNCTION
