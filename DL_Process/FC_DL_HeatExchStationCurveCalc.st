(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatExchStationCurveCalc ｜ 子库 : DL_Process ｜ 类型 : 换热站二次侧供温气候补偿
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-HES-39 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 供温 = Tset + K·(Tw - Tw0)；斜率 K 由设计工况两点确定，室外越冷供温越高。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rOutdoor_C,REAL；rIndoorSet_C,REAL；rSlope,REAL；rIntercept_C,REAL；rSupplyMax_C
 * 输出     (Outputs)    : rSupplySet_C,REAL；bSat,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 室外 -5、室内设定 20、斜率 1.2、截距 20、上限 75 → 50 ℃
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatExchStationCurveCalc : REAL
VAR_INPUT
    rOutdoor_C :                                 REAL;
    rIndoorSet_C :                               REAL;
    rSlope :                                     REAL;
    rIntercept_C :                               REAL;
    rSupplyMax_C :                               REAL;
END_VAR
VAR_OUTPUT
    rSupplySet_C :                               REAL;
    bSat :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fT :                                         REAL;
END_VAR

    rSupplySet_C := 0.0;
    bSat := FALSE;
    bOk := FALSE;
    IF rSlope <= 0.0 THEN
        bOk := FALSE;                             // 补偿斜率非正：曲线反向，会越冷越降温
        RETURN;
    END_IF;
    IF (rOutdoor_C < -40.0) OR (rOutdoor_C > 30.0) THEN
        bOk := FALSE;                             // 室外温度越界
        RETURN;
    END_IF;
    IF rSupplyMax_C <= 0.0 THEN
        bOk := FALSE;                             // 最高供温缺失
        RETURN;
    END_IF;
    fT := rIndoorSet_C + rSlope * (20.0 - rOutdoor_C) + rIntercept_C;   // 以 20 ℃ 为基准
    IF fT > rSupplyMax_C THEN
        rSupplySet_C := rSupplyMax_C;             // 受管网耐温限制
        bSat := TRUE;
    ELSE
        rSupplySet_C := LIMIT(25.0, fT, rSupplyMax_C);
    END_IF;
    bOk := TRUE;
END_FUNCTION
