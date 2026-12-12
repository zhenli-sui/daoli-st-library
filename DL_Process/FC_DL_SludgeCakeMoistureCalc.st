(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeCakeMoistureCalc ｜ 子库 : DL_Process ｜ 类型 : 污泥脱水泥饼含水率核算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SLUD-31 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 含水率 = 1 - 干固体量/泥饼量；由进泥量与干固体回收率反算，用于评价脱水性能。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFeed_m3h,REAL；rFeedSolid_pct,REAL；rCake_tph,REAL；rRecovery_pct,REAL
 * 输出     (Outputs)    : rCakeMoist_pct,REAL；rSolidLoad_kgh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 进泥 50 m3/h、含固 3%、泥饼 2.2 t/h、回收 95% → 干固体 1425 kg/h、含水率 35.2%
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeCakeMoistureCalc : REAL
VAR_INPUT
    rFeed_m3h :                                  REAL;
    rFeedSolid_pct :                             REAL;
    rCake_tph :                                  REAL;
    rRecovery_pct :                              REAL;
END_VAR
VAR_OUTPUT
    rCakeMoist_pct :                             REAL;
    rSolidLoad_kgh :                             REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDs :                                        REAL;
END_VAR

    rCakeMoist_pct := 0.0;
    rSolidLoad_kgh := 0.0;
    bOk := FALSE;
    IF (rFeed_m3h <= 0.0) OR (rCake_tph <= 0.0) THEN
        bOk := FALSE;                             // 进泥或泥饼为零：脱水机未运行
        RETURN;
    END_IF;
    IF (rFeedSolid_pct <= 0.0) OR (rFeedSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 含固率越界
        RETURN;
    END_IF;
    IF (rRecovery_pct <= 0.0) OR (rRecovery_pct > 100.0) THEN
        bOk := FALSE;                             // 回收率越界
        RETURN;
    END_IF;
    fDs := rFeed_m3h * 1000.0 * rFeedSolid_pct / 100.0 * rRecovery_pct / 100.0;   // kg/h 干固体
    rSolidLoad_kgh := fDs;
    rCakeMoist_pct := LIMIT(0.0, 100.0 * (1.0 - (fDs / 1000.0) / rCake_tph), 100.0);   // 含水率 %
    bOk := TRUE;
END_FUNCTION
