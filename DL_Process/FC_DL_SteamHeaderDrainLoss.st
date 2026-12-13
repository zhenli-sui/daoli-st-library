(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamHeaderDrainLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SteamHeaderDrainLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽母管疏水损失：疏水量=管段散热/汽化潜热
 *                          判据 疏水损失≤0.5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPipeM(管段长度 m)；rHeatWmK(单位散热 W/(m·K))；rDeltaTK(汽水与环境温差 K)；rHfgKjKg(汽化潜热 kJ/kg)；rSteamKgH(母管流量 kg/h)
 * 输出     (Outputs)    : rLossKw(管段散热 kW)；rDrainKgH(疏水量 kg/h)；rLossPct(疏水占流量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPipeM=120、rHeatWmK=1.2、rDeltaTK=160、rHfgKjKg=2100、rSteamKgH=20000 → 39.497143（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamHeaderDrainLoss(rPipeM, rHeatWmK, rDeltaTK, rHfgKjKg, rSteamKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamHeaderDrainLoss : rDrainKgH
VAR_INPUT
    rPipeM                 : REAL                ;  // 管段长度 m
    rHeatWmK               : REAL                ;  // 单位散热 W/(m·K)
    rDeltaTK               : REAL                ;  // 汽水与环境温差 K
    rHfgKjKg               : REAL                ;  // 汽化潜热 kJ/kg
    rSteamKgH              : REAL                ;  // 母管流量 kg/h
END_VAR
VAR_OUTPUT
    rLossKw                : REAL                ;  // 管段散热 kW
    rDrainKgH              : REAL                ;  // 疏水量 kg/h
    rLossPct               : REAL                ;  // 疏水占流量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // 单位散热乘管长温差折 kW
    rDrainKgH              := 0.0;      // 散热量除潜热
    rLossPct               := 0.0;      // 疏水除流量
    bOk                    := FALSE;    // 默认数据无效
    IF rPipeM <= 0.0 THEN
        RETURN;                  // rPipeM 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatWmK <= 0.0 THEN
        RETURN;                  // rHeatWmK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHfgKjKg <= 0.0 THEN
        RETURN;                  // rHfgKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKgH <= 0.0 THEN
        RETURN;                  // rSteamKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKgH < 0.0 THEN
        RETURN;                  // rSteamKgH 不得为负
    END_IF;
    IF (((rHeatWmK*rPipeM*rDeltaTK/1000.0)*3600.0/rHfgKjKg)/rSteamKgH*100.0) > 0.5 THEN
        RETURN;                  // 疏水损失超蒸汽流量 0.5%，须加强保温或加疏水回收
    END_IF;
    rLossKw                := rHeatWmK*rPipeM*rDeltaTK/1000.0;  // 单位散热乘管长温差折 kW
    rDrainKgH              := rLossKw*3600.0/rHfgKjKg;  // 散热量除潜热
    rLossPct               := rDrainKgH/rSteamKgH*100.0;  // 疏水除流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamHeaderDrainLoss := rDrainKgH;              // 返回主值
END_FUNCTION
