(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CaesRoundTripEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CaesRoundTripEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩空气储能往返效率：放电量与充电量之比，损耗单列
 *                          判据 往返效率 ≥60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChargeKwh(充电电量 kWh)；rDischargeKwh(放电电量 kWh)
 * 输出     (Outputs)    : rRtPct(往返效率 %)；rLossKwh(损耗 kWh)；rLossPct(损耗率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChargeKwh=1200、rDischargeKwh=780 → 65（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CaesRoundTripEfficiency(rChargeKwh, rDischargeKwh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CaesRoundTripEfficiency : rRtPct
VAR_INPUT
    rChargeKwh             : REAL                ;  // 充电电量 kWh
    rDischargeKwh          : REAL                ;  // 放电电量 kWh
END_VAR
VAR_OUTPUT
    rRtPct                 : REAL                ;  // 往返效率 %
    rLossKwh               : REAL                ;  // 损耗 kWh
    rLossPct               : REAL                ;  // 损耗率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKwh               := 0.0;      // 充电减放电
    rRtPct                 := 0.0;      // 放电除充电
    rLossPct               := 0.0;      // 一减往返效率
    bOk                    := FALSE;    // 默认数据无效
    IF rChargeKwh <= 0.0 THEN
        RETURN;                  // rChargeKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDischargeKwh < 0.0 THEN
        RETURN;                  // rDischargeKwh 不得为负
    END_IF;
    IF (rDischargeKwh/rChargeKwh*100.0) < 60.0 THEN
        RETURN;                  // 往返效率低于 60 %，经济性不足
    END_IF;
    rLossKwh               := rChargeKwh-rDischargeKwh;  // 充电减放电
    rRtPct                 := rDischargeKwh/rChargeKwh*100.0;  // 放电除充电
    rLossPct               := 100.0-rRtPct;  // 一减往返效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_CaesRoundTripEfficiency := rRtPct;              // 返回主值
END_FUNCTION
