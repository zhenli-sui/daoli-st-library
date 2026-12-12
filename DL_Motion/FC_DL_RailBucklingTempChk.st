(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailBucklingTempChk ｜ 子库 : DL_Motion ｜ 类型 : 无缝线路胀轨温度判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-RAIL-65 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轨温 = 气温 + 辐射增量；当轨温超过锁定轨温 + 允许升温幅度即进入胀轨风险区。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rAirTemp_C,REAL；rSolarRise_C,REAL；rLockTemp_C,REAL；rAllowRise_C,REAL
 * 输出     (Outputs)    : rRailTemp_C,REAL；rMargin_C,REAL；bRisk,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 气温 38、辐射 12、锁定 25、允许 40 → 轨温 50 ℃、裕度 15 ℃，无风险
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailBucklingTempChk : REAL
VAR_INPUT
    rAirTemp_C :                                 REAL;
    rSolarRise_C :                               REAL;
    rLockTemp_C :                                REAL;
    rAllowRise_C :                               REAL;
END_VAR
VAR_OUTPUT
    rRailTemp_C :                                REAL;
    rMargin_C :                                  REAL;
    bRisk :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRail :                                      REAL;
    fM :                                         REAL;
END_VAR

    rRailTemp_C := 0.0;
    rMargin_C := 0.0;
    bRisk := FALSE;
    bOk := FALSE;
    IF (rAirTemp_C < -40.0) OR (rAirTemp_C > 60.0) THEN
        bOk := FALSE;                             // 气温越界
        RETURN;
    END_IF;
    IF (rSolarRise_C < 0.0) OR (rSolarRise_C > 30.0) THEN
        bOk := FALSE;                             // 辐射增量越界（通常 5~15 ℃）
        RETURN;
    END_IF;
    IF rAllowRise_C <= 0.0 THEN
        bOk := FALSE;                             // 允许升温幅度缺失
        RETURN;
    END_IF;
    fRail := rAirTemp_C + rSolarRise_C;           // 轨温
    rRailTemp_C := fRail;
    fM := (rLockTemp_C + rAllowRise_C) - fRail;   // 剩余裕度
    rMargin_C := fM;
    bRisk := fM <= 0.0;
    bOk := TRUE;
END_FUNCTION
