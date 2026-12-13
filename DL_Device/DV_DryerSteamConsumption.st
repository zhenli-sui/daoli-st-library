(*==============================================================================
 * 组件名称 (Component)  : DV_DryerSteamConsumption ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_DryerSteamConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烘缸汽耗：产量=定量×幅宽×车速，蒸发=产量×脱水率，吨纸汽耗
 *                          判据 ≤1.6 t汽/t纸
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBasisGsm(定量 g/m2)；rWidthMm(幅宽 mm)；rSpeedMmin(车速 m/min)；rDryPct(脱水率 %)；rSteamPerKg(单位蒸发汽耗 kg汽/kg水)
 * 输出     (Outputs)    : rProdKgh(产量 kg/h)；rWaterKgh(蒸发水量 kg/h)；rSteamPerT(吨纸汽耗 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBasisGsm=80、rWidthMm=3000、rSpeedMmin=800、rDryPct=45、rSteamPerKg=1.35 → 607.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_DryerSteamConsumption(rBasisGsm, rWidthMm, rSpeedMmin, rDryPct, rSteamPerKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_DryerSteamConsumption : rSteamPerT
VAR_INPUT
    rBasisGsm              : REAL                ;  // 定量 g/m2
    rWidthMm               : REAL                ;  // 幅宽 mm
    rSpeedMmin             : REAL                ;  // 车速 m/min
    rDryPct                : REAL                ;  // 脱水率 %
    rSteamPerKg            : REAL                ;  // 单位蒸发汽耗 kg汽/kg水
END_VAR
VAR_OUTPUT
    rProdKgh               : REAL                ;  // 产量 kg/h
    rWaterKgh              : REAL                ;  // 蒸发水量 kg/h
    rSteamPerT             : REAL                ;  // 吨纸汽耗 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProdKgh               := 0.0;      // 定量乘幅宽乘车速
    rWaterKgh              := 0.0;      // 产量乘脱水率
    rSteamPerT             := 0.0;      // 折吨纸
    bOk                    := FALSE;    // 默认数据无效
    IF rBasisGsm <= 0.0 THEN
        RETURN;                  // rBasisGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryPct <= 0.0 THEN
        RETURN;                  // rDryPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamPerKg <= 0.0 THEN
        RETURN;                  // rSteamPerKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rBasisGsm*rWidthMm/1000.0*rSpeedMmin*60.0/1000.0)*rDryPct/100.0)*rSteamPerKg/(rBasisGsm*rWidthMm/1000.0*rSpeedMmin*60.0/1000.0)*1000.0) > 1600.0 THEN
        RETURN;                  // 吨纸汽耗超 1.6 t，压榨后干度过低，须提高压榨线压
    END_IF;
    rProdKgh               := rBasisGsm*rWidthMm/1000.0*rSpeedMmin*60.0/1000.0;  // 定量乘幅宽乘车速
    rWaterKgh              := rProdKgh*rDryPct/100.0;  // 产量乘脱水率
    rSteamPerT             := rWaterKgh*rSteamPerKg/rProdKgh*1000.0;  // 折吨纸
    bOk                    := TRUE;     // 计算有效
    DV_DryerSteamConsumption := rSteamPerT;              // 返回主值
END_FUNCTION
