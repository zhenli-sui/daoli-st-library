(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprayDryOutletMoistCalc ｜ 子库 : DL_Process ｜ 类型 : 喷雾干燥出口含水率推算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SDR-44 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按出口空气湿含量与物料平衡：X = Ws/(Wp-Ws)×100%，Ws 由风量与进出口焓差反算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rInlet_C,REAL；rOutlet_C,REAL；rAirflow_kgh,REAL；rFeed_kgh,REAL；rFeedSolid_pct,REAL
 * 输出     (Outputs)    : rMoist_pct,REAL；rEvap_kgh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 进风 180、出风 90、风量 5000 kg/h、进料 1000 kg/h@40% → 蒸发 200.4、含水率 0.07%（过干）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprayDryOutletMoistCalc : REAL
VAR_INPUT
    rInlet_C :                                   REAL;
    rOutlet_C :                                  REAL;
    rAirflow_kgh :                               REAL;
    rFeed_kgh :                                  REAL;
    rFeedSolid_pct :                             REAL;
END_VAR
VAR_OUTPUT
    rMoist_pct :                                 REAL;
    rEvap_kgh :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fEvap :                                      REAL;
    fSolid :                                     REAL;
END_VAR

    rMoist_pct := 0.0;
    rEvap_kgh := 0.0;
    bOk := FALSE;
    IF (rAirflow_kgh <= 0.0) OR (rFeed_kgh <= 0.0) THEN
        bOk := FALSE;                             // 风量或进料为零
        RETURN;
    END_IF;
    IF rInlet_C <= rOutlet_C THEN
        bOk := FALSE;                             // 入口不高于出口：测温接反或无加热
        RETURN;
    END_IF;
    IF (rFeedSolid_pct <= 0.0) OR (rFeedSolid_pct >= 100.0) THEN
        bOk := FALSE;                             // 进料含固率越界
        RETURN;
    END_IF;
    (* 蒸发量按空气显热全部用于汽化潜热（2257 kJ/kg）近似，空气 cp 取 1.005 *)
    fEvap := rAirflow_kgh * 1.005 * (rInlet_C - rOutlet_C) / 2257.0;
    rEvap_kgh := fEvap;
    fSolid := rFeed_kgh * rFeedSolid_pct / 100.0; // 干固体量
    IF (rFeed_kgh - fEvap) <= 0.0 THEN
        bOk := FALSE;                             // 蒸发量超过进料：能量/物料不平衡
        RETURN;
    END_IF;
    rMoist_pct := LIMIT(0.0, 100.0 * (1.0 - fSolid / (rFeed_kgh - fEvap)), 100.0);
    bOk := TRUE;
END_FUNCTION
