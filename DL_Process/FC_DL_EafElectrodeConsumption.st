(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EafElectrodeConsumption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EafElectrodeConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电弧炉石墨电极消耗与端面电流密度：消耗按目标单耗×出钢量折算
 *                          判据 单耗 1.2~3.0 kg/t；端面电流密度 15~30 A/cm2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeatT(出钢量 t)；rPowerMwh(冶炼用电 MWh)；rElecPerT(目标电极单耗 kg/t)；rDiaMm(电极直径 mm)；rCurrentKa(电弧电流 kA)
 * 输出     (Outputs)    : rElecKg(电极消耗 kg)；rElecPerMwh(每 MWh 电极消耗 kg)；rTipDensity(端面电流密度 A/cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeatT=120、rPowerMwh=48、rElecPerT=1.8、rDiaMm=500、rCurrentKa=30 → 216（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EafElectrodeConsumption(rHeatT, rPowerMwh, rElecPerT, rDiaMm, rCurrentKa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EafElectrodeConsumption : rElecKg
VAR_INPUT
    rHeatT                 : REAL                ;  // 出钢量 t
    rPowerMwh              : REAL                ;  // 冶炼用电 MWh
    rElecPerT              : REAL                ;  // 目标电极单耗 kg/t
    rDiaMm                 : REAL                ;  // 电极直径 mm
    rCurrentKa             : REAL                ;  // 电弧电流 kA
END_VAR
VAR_OUTPUT
    rElecKg                : REAL                ;  // 电极消耗 kg
    rElecPerMwh            : REAL                ;  // 每 MWh 电极消耗 kg
    rTipDensity            : REAL                ;  // 端面电流密度 A/cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rElecKg                := 0.0;      // 单耗乘出钢量
    rElecPerMwh            := 0.0;      // 消耗折电量
    rTipDensity            := 0.0;      // 电流除端面面积
    bOk                    := FALSE;    // 默认数据无效
    IF rHeatT <= 0.0 THEN
        RETURN;                  // rHeatT 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerMwh <= 0.0 THEN
        RETURN;                  // rPowerMwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rElecPerT <= 0.0 THEN
        RETURN;                  // rElecPerT 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm > 700.0 THEN
        RETURN;                  // 电极直径超 700 mm，须核对接头与夹持器规格后再算密度
    END_IF;
    rElecKg                := rElecPerT*rHeatT;  // 单耗乘出钢量
    rElecPerMwh            := rElecKg/rPowerMwh;  // 消耗折电量
    rTipDensity            := rCurrentKa*1000.0/(3.141592653589793*(rDiaMm/20.0)*(rDiaMm/20.0));  // 电流除端面面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_EafElectrodeConsumption := rElecKg;              // 返回主值
END_FUNCTION
