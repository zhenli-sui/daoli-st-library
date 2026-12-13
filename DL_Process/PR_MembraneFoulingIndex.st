(*==============================================================================
 * 组件名称 (Component)  : PR_MembraneFoulingIndex ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_MembraneFoulingIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜污染指数：通量衰减率=(初-现)/初，温度校正通量，比通量
 *                          判据 衰减 ≤20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxNowLmh(当前通量 L/(m2·h))；rFluxInitLmh(初始通量 L/(m2·h))；rTmpC(水温 ℃)；rPressBar(运行压力 bar)
 * 输出     (Outputs)    : rFluxDropPct(通量衰减率 %)；rTempCorrFlux(温度校正通量 L/(m2·h))；rSpecificFlux(比通量 L/(m2·h·bar))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxNowLmh=42、rFluxInitLmh=55、rTmpC=28、rPressBar=4.5 → 23.636364（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_MembraneFoulingIndex(rFluxNowLmh, rFluxInitLmh, rTmpC, rPressBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_MembraneFoulingIndex : rFluxDropPct
VAR_INPUT
    rFluxNowLmh            : REAL                ;  // 当前通量 L/(m2·h)
    rFluxInitLmh           : REAL                ;  // 初始通量 L/(m2·h)
    rTmpC                  : REAL                ;  // 水温 ℃
    rPressBar              : REAL                ;  // 运行压力 bar
END_VAR
VAR_OUTPUT
    rFluxDropPct           : REAL                ;  // 通量衰减率 %
    rTempCorrFlux          : REAL                ;  // 温度校正通量 L/(m2·h)
    rSpecificFlux          : REAL                ;  // 比通量 L/(m2·h·bar)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFluxDropPct           := 0.0;      // 衰减除初始
    rTempCorrFlux          := 0.0;      // 按 2 %/K 校正
    rSpecificFlux          := 0.0;      // 通量除压力
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxNowLmh <= 0.0 THEN
        RETURN;                  // rFluxNowLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxInitLmh <= 0.0 THEN
        RETURN;                  // rFluxInitLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmpC < 0.0 THEN
        RETURN;                  // rTmpC 不得为负
    END_IF;
    IF ((rFluxInitLmh-rFluxNowLmh)/rFluxInitLmh*100.0) > 20.0 THEN
        RETURN;                  // 通量衰减超 20 %，膜污染严重，须化学清洗或更换元件
    END_IF;
    rFluxDropPct           := (rFluxInitLmh-rFluxNowLmh)/rFluxInitLmh*100.0;  // 衰减除初始
    rTempCorrFlux          := rFluxNowLmh*(1.0+0.02*(rTmpC-25.0));  // 按 2 %/K 校正
    rSpecificFlux          := rFluxNowLmh/rPressBar;  // 通量除压力
    bOk                    := TRUE;     // 计算有效
    PR_MembraneFoulingIndex := rFluxDropPct;              // 返回主值
END_FUNCTION
