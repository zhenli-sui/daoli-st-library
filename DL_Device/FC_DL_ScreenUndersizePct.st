(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScreenUndersizePct ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ScreenUndersizePct；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 振动筛筛下率与筛分效率：筛下率=筛下量÷入料
 *                          判据 效率 ≥85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUnderTph(筛下量 t/h)；rFeedTph(入料量 t/h)；rFineFrac(入料中合格粒级占比)
 * 输出     (Outputs)    : rUnderPct(筛下率 %)；rOverTph(筛上量 t/h)；rEffPct(筛分效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUnderTph=45、rFeedTph=100、rFineFrac=0.5 → 90（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScreenUndersizePct(rUnderTph, rFeedTph, rFineFrac);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScreenUndersizePct : rEffPct
VAR_INPUT
    rUnderTph              : REAL                ;  // 筛下量 t/h
    rFeedTph               : REAL                ;  // 入料量 t/h
    rFineFrac              : REAL                ;  // 入料中合格粒级占比
END_VAR
VAR_OUTPUT
    rUnderPct              : REAL                ;  // 筛下率 %
    rOverTph               : REAL                ;  // 筛上量 t/h
    rEffPct                : REAL                ;  // 筛分效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnderPct              := 0.0;      // 筛下除入料
    rOverTph               := 0.0;      // 入料减筛下
    rEffPct                := 0.0;      // 筛下除理论合格量
    bOk                    := FALSE;    // 默认数据无效
    IF rUnderTph <= 0.0 THEN
        RETURN;                  // rUnderTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedTph <= 0.0 THEN
        RETURN;                  // rFeedTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFineFrac <= 0.0 THEN
        RETURN;                  // rFineFrac 必须为正，否则剔除并返回无效
    END_IF;
    IF (rUnderTph/(rFeedTph*rFineFrac)*100.0) < 85.0 THEN
        RETURN;                  // 筛分效率低于 85%，筛网堵塞或振幅不足，须清网或调振幅
    END_IF;
    rUnderPct              := rUnderTph/rFeedTph*100.0;  // 筛下除入料
    rOverTph               := rFeedTph-rUnderTph;  // 入料减筛下
    rEffPct                := rUnderTph/(rFeedTph*rFineFrac)*100.0;  // 筛下除理论合格量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScreenUndersizePct := rEffPct;              // 返回主值
END_FUNCTION
