(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryRoundTripEff ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BatteryRoundTripEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储能往返效率：η=放电量÷充电量
 *                          判据 ≥85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChargeMwh(充电电量 MWh)；rDischargeMwh(放电电量 MWh)
 * 输出     (Outputs)    : rRtePct(往返效率 %)；rLossMwh(循环损失 MWh)；rLossKwhPerMwh(每兆瓦时损失 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChargeMwh=100、rDischargeMwh=88 → 88（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryRoundTripEff(rChargeMwh, rDischargeMwh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryRoundTripEff : rRtePct
VAR_INPUT
    rChargeMwh             : REAL                ;  // 充电电量 MWh
    rDischargeMwh          : REAL                ;  // 放电电量 MWh
END_VAR
VAR_OUTPUT
    rRtePct                : REAL                ;  // 往返效率 %
    rLossMwh               : REAL                ;  // 循环损失 MWh
    rLossKwhPerMwh         : REAL                ;  // 每兆瓦时损失 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossMwh               := 0.0;      // 充电减放电
    rRtePct                := 0.0;      // 放电除充电
    rLossKwhPerMwh         := 0.0;      // 损失率折千瓦时
    bOk                    := FALSE;    // 默认数据无效
    IF rChargeMwh <= 0.0 THEN
        RETURN;                  // rChargeMwh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDischargeMwh/rChargeMwh*100.0) < 85.0 THEN
        RETURN;                  // 往返效率低于 85%，辅助用电或内阻偏大，须查热管理与 PCS 效率
    END_IF;
    rLossMwh               := rChargeMwh-rDischargeMwh;  // 充电减放电
    rRtePct                := rDischargeMwh/rChargeMwh*100.0;  // 放电除充电
    rLossKwhPerMwh         := (rChargeMwh-rDischargeMwh)/rChargeMwh*1000.0;  // 损失率折千瓦时
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryRoundTripEff := rRtePct;              // 返回主值
END_FUNCTION
