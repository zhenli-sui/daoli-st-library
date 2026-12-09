(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SugarCaneCrushingExtractionCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   甘蔗压榨抽出率核算。
 *   由蔗渣量、蔗渣含糖分与甘蔗含糖分，算出压榨抽出率，
 *   低于下限提示调整辊距或增加渗浸水量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据压榨抽出率 E = 1 - (蔗渣量×蔗渣含糖)/(甘蔗量×甘蔗含糖)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 甘蔗量 0..5000 t/h；甘蔗含糖 0..25 %；蔗渣量 0..2000 t/h；蔗渣含糖 0..10 %
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCaneTph          : REAL ｜ 甘蔗处理量 t/h
// [IN] rCaneSugarPct     : REAL ｜ 甘蔗含糖分 %
// [IN] rBagasseTph       : REAL ｜ 蔗渣量 t/h
// [IN] rBagasseSugarPct  : REAL ｜ 蔗渣含糖分 %
// [IN] rMinExtPct        : REAL ｜ 抽出率下限 %
// [OUT] rExtPct           : REAL ｜ 压榨抽出率 %
// [OUT] rSugarLossTph     : REAL ｜ 糖分损失 t/h
// [OUT] bLow              : BOOL ｜ 低于下限
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Loss=Bagasse*BagSugar%；E=(1-Loss/(Cane*CaneSugar%))*100
// 调用示例 / usage:
//   rE := FC_DL_SugarCaneCrushingExtractionCalc(1200.0, 14.0, 300.0, 2.4, 95.0, rLoss, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SugarCaneCrushingExtractionCalc : REAL
VAR_INPUT
    rCaneTph         : REAL   ; // 甘蔗处理量 t/h
    rCaneSugarPct    : REAL   ; // 甘蔗含糖分 %
    rBagasseTph      : REAL   ; // 蔗渣量 t/h
    rBagasseSugarPct : REAL   ; // 蔗渣含糖分 %
    rMinExtPct       : REAL   ; // 抽出率下限 %

END_VAR
VAR_OUTPUT
    rExtPct          : REAL   ; // 压榨抽出率 %
    rSugarLossTph    : REAL   ; // 糖分损失 t/h
    bLow             : BOOL   ; // 低于下限
    bOk              : BOOL   ; // 参数合法

END_VAR
VAR
        rLoss : REAL ;  // 糖分损失 t/h
        rIn : REAL ;   // 甘蔗带入糖量 t/h
END_VAR
        rExtPct := 0.0;
        rSugarLossTph := 0.0;
        bLow := FALSE;
        bOk := FALSE;
        IF (rCaneTph <= 0.0) OR (rCaneSugarPct <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rBagasseTph < 0.0) OR (rBagasseSugarPct < 0.0) THEN
            RETURN;
        END_IF;
        rIn := rCaneTph * rCaneSugarPct / 100.0;
        rLoss := rBagasseTph * rBagasseSugarPct / 100.0;
        (* 损失不可能超过带入量，否则判定数据异常 *)
        IF rLoss > rIn THEN
            RETURN;
        END_IF;
        rSugarLossTph := rLoss;
        rExtPct := (1.0 - rLoss / rIn) * 100.0;
        bLow := rExtPct < rMinExtPct;
        bOk := TRUE;
        FC_DL_SugarCaneCrushingExtractionCalc := rExtPct;
END_FUNCTION
