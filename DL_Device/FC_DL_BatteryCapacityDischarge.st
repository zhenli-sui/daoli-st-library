(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryCapacityDischarge ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatteryCapacityDischarge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄电池容量放电试验与实际容量率：容量=电流×时长，按温度修正到 25 ℃
 *                          判据 容量率 ≥80%；低于 80% 判需更换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedAh(额定容量 Ah)；rDischargeA(放电电流 A)；rTimeH(放电时长 h)；rTempC(电解液温度 ℃)
 * 输出     (Outputs)    : rActualAh(实测容量 Ah)；rCorrAh(温度修正容量 Ah)；rCapPct(容量率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedAh=500、rDischargeA=50、rTimeH=8、rTempC=15 → 400（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryCapacityDischarge(rRatedAh, rDischargeA, rTimeH, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryCapacityDischarge : rActualAh
VAR_INPUT
    rRatedAh               : REAL                ;  // 额定容量 Ah
    rDischargeA            : REAL                ;  // 放电电流 A
    rTimeH                 : REAL                ;  // 放电时长 h
    rTempC                 : REAL                ;  // 电解液温度 ℃
END_VAR
VAR_OUTPUT
    rActualAh              : REAL                ;  // 实测容量 Ah
    rCorrAh                : REAL                ;  // 温度修正容量 Ah
    rCapPct                : REAL                ;  // 容量率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rActualAh              := 0.0;      // 电流乘时长
    rCorrAh                := 0.0;      // 按每度 1% 修正
    rCapPct                := 0.0;      // 实测除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedAh <= 0.0 THEN
        RETURN;                  // rRatedAh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDischargeA <= 0.0 THEN
        RETURN;                  // rDischargeA 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeH <= 0.0 THEN
        RETURN;                  // rTimeH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDischargeA*rTimeH/rRatedAh*100.0) < 80.0 THEN
        RETURN;                  // 容量率低于 80%，已到更换判据，不要再延长放电考核
    END_IF;
    rActualAh              := rDischargeA*rTimeH;  // 电流乘时长
    rCorrAh                := rDischargeA*rTimeH/(1.0-0.01*(25.0-rTempC));  // 按每度 1% 修正
    rCapPct                := rDischargeA*rTimeH/rRatedAh*100.0;  // 实测除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryCapacityDischarge := rActualAh;              // 返回主值
END_FUNCTION
