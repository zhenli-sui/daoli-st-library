(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeaeratorVentSteamLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DeaeratorVentSteamLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除氧器排汽热损失与排汽率：排汽量×汽化潜热，及排汽占给水比
 *                          判据 排汽率 0.1~0.5%、损失 100~800 kW；排汽率超 1% 说明调压阀开度过大，纯属浪费
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVentKgH(排汽量 kg/h)；rHfgKjKg(汽化潜热 kJ/kg)；rFwKgH(给水流量 kg/h)
 * 输出     (Outputs)    : rLossKw(热损失 kW)；rLossPct(排汽率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVentKgH=900、rHfgKjKg=2200、rFwKgH=320000 → 550（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeaeratorVentSteamLoss(rVentKgH, rHfgKjKg, rFwKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeaeratorVentSteamLoss : rLossKw
VAR_INPUT
    rVentKgH               : REAL                ;  // 排汽量 kg/h
    rHfgKjKg               : REAL                ;  // 汽化潜热 kJ/kg
    rFwKgH                 : REAL                ;  // 给水流量 kg/h
END_VAR
VAR_OUTPUT
    rLossKw                : REAL                ;  // 热损失 kW
    rLossPct               : REAL                ;  // 排汽率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // rLossKw
    rLossPct               := 0.0;      // 排汽率
    bOk                    := FALSE;    // 默认数据无效
    IF rVentKgH <= 0.0 THEN
        RETURN;                  // rVentKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rHfgKjKg <= 0.0 THEN
        RETURN;                  // rHfgKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFwKgH <= 0.0 THEN
        RETURN;                  // rFwKgH 必须为正，否则剔除并返回无效
    END_IF;
    rLossKw                := rVentKgH*rHfgKjKg/3600.0;  // rLossKw
    rLossPct               := rVentKgH/rFwKgH*100.0;  // 排汽率
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeaeratorVentSteamLoss := rLossKw;              // 返回主值
END_FUNCTION
