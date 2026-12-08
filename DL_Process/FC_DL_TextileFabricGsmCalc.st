(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileFabricGsmCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   坯布克重偏差与送纱调整率。
 *   按实测与目标克重算偏差百分比，给出送纱量反向调整率，
 *   并给出是否超出工艺容差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据针织物克重（GSM）与线圈长度近似反比关系及染整前克重容差惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 克重 20..1200 g/m²；容差 1..10 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rGsmMeas          : REAL ｜ 实测克重 g/m²
// [IN] rGsmTarget        : REAL ｜ 目标克重 g/m²
// [IN] rWidthCm          : REAL ｜ 幅宽 cm
// [IN] rTolPct           : REAL ｜ 容差 %
// [OUT] rDevPct           : REAL ｜ 偏差 %
// [OUT] rAdjustPct        : REAL ｜ 送纱调整率 %（正=加密）
// [OUT] bInTol            : BOOL ｜ 是否在容差内
// 计算口径 / formula: dev=(meas-target)/target*100；adjust=(target-meas)/meas*100
// 调用示例 / usage:
//   rDev := FC_DL_TextileFabricGsmCalc(185.0, 180.0, 180.0, 3.0, rAdj, bIn);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileFabricGsmCalc : REAL
VAR_INPUT
        rGsmMeas   : REAL ;  // 实测克重 g/m²
        rGsmTarget : REAL ;  // 目标克重 g/m²
        rWidthCm   : REAL ;  // 幅宽 cm
        rTolPct    : REAL ;  // 容差 %

END_VAR
VAR_OUTPUT
        rDevPct    : REAL ;  // 偏差 %
        rAdjustPct : REAL ;  // 送纱调整 %
        bInTol     : BOOL ;  // 容差内

END_VAR
VAR
        rAbsDev : REAL ;  // 偏差绝对值
END_VAR
        rDevPct := 0.0;
        rAdjustPct := 0.0;
        bInTol := FALSE;
        IF (rGsmMeas <= 0.0) OR (rGsmTarget <= 0.0) THEN
            FC_DL_TextileFabricGsmCalc := 0.0;
            RETURN;
        END_IF;
        IF (rWidthCm <= 0.0) OR (rTolPct <= 0.0) THEN
            FC_DL_TextileFabricGsmCalc := 0.0;
            RETURN;
        END_IF;
        rDevPct := (rGsmMeas - rGsmTarget) / rGsmTarget * 100.0;
        (* 克重偏重则减少送纱，偏轻则增加送纱 *)
        rAdjustPct := (rGsmTarget - rGsmMeas) / rGsmMeas * 100.0;
        rAbsDev := rDevPct;
        IF rAbsDev < 0.0 THEN
            rAbsDev := -rAbsDev;
        END_IF;
        bInTol := rAbsDev <= rTolPct;
        FC_DL_TextileFabricGsmCalc := rDevPct;
END_FUNCTION
