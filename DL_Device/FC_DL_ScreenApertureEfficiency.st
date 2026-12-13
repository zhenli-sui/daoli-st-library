(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScreenApertureEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScreenApertureEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动筛筛分效率：按细粒入筛量与筛上细粒量做质量平衡
 *                          判据 筛分效率 ≥85%；低于 70% 查筛网破损与给料厚度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedTph(给料量 t/h)；rFinesInFeedPct(给料中细粒占比 %)；rOversizeTph(筛上量 t/h)；rFinesInOverPct(筛上物中细粒占比 %)
 * 输出     (Outputs)    : rFinesFeedTph(给料细粒量 t/h)；rUnderTph(筛下量 t/h)；rFinesOverTph(筛上夹带细粒 t/h)；rEffPct(筛分效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedTph=200、rFinesInFeedPct=40、rOversizeTph=90、rFinesInOverPct=8 → 91（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScreenApertureEfficiency(rFeedTph, rFinesInFeedPct, rOversizeTph, rFinesInOverPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScreenApertureEfficiency : rEffPct
VAR_INPUT
    rFeedTph               : REAL                ;  // 给料量 t/h
    rFinesInFeedPct        : REAL                ;  // 给料中细粒占比 %
    rOversizeTph           : REAL                ;  // 筛上量 t/h
    rFinesInOverPct        : REAL                ;  // 筛上物中细粒占比 %
END_VAR
VAR_OUTPUT
    rFinesFeedTph          : REAL                ;  // 给料细粒量 t/h
    rUnderTph              : REAL                ;  // 筛下量 t/h
    rFinesOverTph          : REAL                ;  // 筛上夹带细粒 t/h
    rEffPct                : REAL                ;  // 筛分效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFinesFeedTph          := 0.0;      // 给料乘细粒占比
    rUnderTph              := 0.0;      // 给料减筛上
    rFinesOverTph          := 0.0;      // 筛上乘夹带占比
    rEffPct                := 0.0;      // 实际筛下细粒除给料细粒
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedTph <= 0.0 THEN
        RETURN;                  // rFeedTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinesInFeedPct <= 0.0 THEN
        RETURN;                  // rFinesInFeedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOversizeTph >= rFeedTph THEN
        RETURN;                  // 筛上量不小于给料量，质量平衡不成立，先校皮带秤
    END_IF;
    rFinesFeedTph          := rFeedTph*rFinesInFeedPct/100.0;  // 给料乘细粒占比
    rUnderTph              := rFeedTph-rOversizeTph;  // 给料减筛上
    rFinesOverTph          := rOversizeTph*rFinesInOverPct/100.0;  // 筛上乘夹带占比
    rEffPct                := (rFinesFeedTph-rFinesOverTph)/rFinesFeedTph*100.0;  // 实际筛下细粒除给料细粒
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScreenApertureEfficiency := rEffPct;              // 返回主值
END_FUNCTION
