(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceBurdenDistributionCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   高炉布料矩阵核算。
 *   由矿批重、焦批重与料层数，算出每层矿焦比、层厚占比与平均矿焦比，
 *   用于判断布料是否偏析以及是否需要调整溜槽角度。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据高炉矿焦比（O/C 3.5~4.5）与层状布料的装料制度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 矿批 5..60 t；焦批 1..20 t；料层数 1..20；层厚系数 0..2
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rOreT             : REAL ｜ 矿批重 t
// [IN] rCokeT            : REAL ｜ 焦批重 t
// [IN] iLayers           : DINT ｜ 料层数
// [IN] rLayerFactor      : REAL ｜ 层厚系数
// [OUT] rOCRatio          : REAL ｜ 矿焦比
// [OUT] rLayerT           : REAL ｜ 平均层厚 t
// [OUT] bBias             : BOOL ｜ 布料偏析预警
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: OC=Ore/Coke；LayerT=(Ore+Coke)*Factor/Layers
// 调用示例 / usage:
//   rOC := FC_DL_BlastFurnaceBurdenDistributionCalc(32.0, 8.0, 6, 1.0, rOC, rLayer, bBias, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BlastFurnaceBurdenDistributionCalc : REAL
VAR_INPUT
    rOreT        : REAL   ; // 矿批重 t
    rCokeT       : REAL   ; // 焦批重 t
    iLayers      : DINT   ; // 料层数
    rLayerFactor : REAL   ; // 层厚系数

END_VAR
VAR_OUTPUT
    rOCRatio     : REAL   ; // 矿焦比
    rLayerT      : REAL   ; // 平均层厚 t
    bBias        : BOOL   ; // 布料偏析预警
    bOk          : BOOL   ; // 参数合法

END_VAR
VAR
        rTot : REAL ;  // 单批总重 t
END_VAR
        rOCRatio := 0.0;
        rLayerT := 0.0;
        bBias := FALSE;
        bOk := FALSE;
        (* 焦批为零无法求矿焦比 *)
        IF (rCokeT <= 0.0) OR (rOreT <= 0.0) THEN
            RETURN;
        END_IF;
        IF (iLayers <= 0) OR (rLayerFactor <= 0.0) THEN
            RETURN;
        END_IF;
        rOCRatio := rOreT / rCokeT;
        (* 层厚按批重、层厚系数与层数折算 *)
        rTot := rOreT + rCokeT;
        rLayerT := rTot * rLayerFactor / DINT_TO_REAL(iLayers);
        (* 矿焦比落在 3.5~4.5 之外视为偏析风险 *)
        bBias := (rOCRatio < 3.5) OR (rOCRatio > 4.5);
        bOk := TRUE;
        FC_DL_BlastFurnaceBurdenDistributionCalc := rOCRatio;
END_FUNCTION
