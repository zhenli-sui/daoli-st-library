(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintAniloxVolumeTransfer
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   网纹辊单位面积传墨量与耗墨速率。
 *   由网穴容积（BCM）、墨密度与转移率算每平方米干墨量，再乘幅宽机速得耗墨速率，
 *   用于墨量平衡与成本核算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据网纹辊 BCM 定义（cm³/m²）与柔印传墨率经验区间（35~65 %）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : BCM 1..20 cm³/m²；密度 0.8..1.6 g/cm³；转移率 20..90 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rBcm              : REAL ｜ 网穴容积 cm³/m²
// [IN] rDensity          : REAL ｜ 油墨密度 g/cm³
// [IN] rEffPct           : REAL ｜ 转移率 %
// [IN] rWidthMm          : REAL ｜ 印刷幅宽 mm
// [IN] rSpeedMpm         : REAL ｜ 机速 m/min
// [OUT] rGramPerM2        : REAL ｜ 单位面积墨量 g/m²
// [OUT] rRateKgH          : REAL ｜ 耗墨速率 kg/h
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: g/m²=BCM*ρ*eff/100；kg/h=g/m²*(w/1000)*(v*60)/1000
// 调用示例 / usage:
//   bOk := FC_DL_PrintAniloxVolumeTransfer(6.5, 1.05, 55.0, 1050.0, 300.0, rG, rKg);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintAniloxVolumeTransfer : BOOL
VAR_INPUT
        rBcm      : REAL ;  // 网穴容积 cm³/m²
        rDensity  : REAL ;  // 油墨密度 g/cm³
        rEffPct   : REAL ;  // 转移率 %
        rWidthMm  : REAL ;  // 幅宽 mm
        rSpeedMpm : REAL ;  // 机速 m/min

END_VAR
VAR_OUTPUT
        rGramPerM2 : REAL ;  // 单位面积墨量 g/m²
        rRateKgH   : REAL ;  // 耗墨速率 kg/h
        bOk        : BOOL ;  // 参数合法

END_VAR
VAR
        rAreaM2h   : REAL ;  // 每小时印面 m²
END_VAR
        rGramPerM2 := 0.0;
        rRateKgH := 0.0;
        bOk := FALSE;
        IF (rBcm <= 0.0) OR (rBcm > 40.0) THEN
            RETURN;
        END_IF;
        IF (rDensity <= 0.0) OR (rEffPct <= 0.0) OR (rEffPct > 100.0) THEN
            RETURN;
        END_IF;
        (* 单位换算：1 cm³/m² * g/cm³ = g/m²，再乘转移率 *)
        rGramPerM2 := rBcm * rDensity * rEffPct / 100.0;
        IF rWidthMm <= 0.0 THEN
            bOk := TRUE;
            FC_DL_PrintAniloxVolumeTransfer := bOk;
            RETURN;
        END_IF;
        (* 每小时印面 = 幅宽(m) * 机速(m/min) * 60 *)
        rAreaM2h := (rWidthMm / 1000.0) * rSpeedMpm * 60.0;
        rRateKgH := rGramPerM2 * rAreaM2h / 1000.0;
        bOk := TRUE;
        FC_DL_PrintAniloxVolumeTransfer := bOk;
END_FUNCTION
