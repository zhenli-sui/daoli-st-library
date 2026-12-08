(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McToolHolderTaperContact
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   刀柄锥面接触压强校核：夹紧力除以锥面有效接触面积得接触压强，
 *   与随转速升高而提高的最小压强要求比较。锥面贴合不足是高速加工振动的
 *   头号来源，却常被归因为"刀具不平衡"。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 10944 工具柄锥度、HSK 空心锥柄标准（ISO 12164）夹紧力与接触要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 夹紧力 N、锥面接触面积 mm²、转速 rpm、刀柄型号系数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rClampForceN : REAL                 ｜ 夹紧力（拉杆/碟簧）[N]
// [IN  ] rTaperAreaMm2: REAL                 ｜ 锥面有效接触面积 [mm²]
// [IN  ] rRpm         : REAL                 ｜ 最高使用转速 [rpm]
// [IN  ] rBaseMpa     : REAL                 ｜ 静态最小接触压强 [MPa]（BT40 常 12）
// [IN  ] rSpeedRef    : REAL                 ｜ 转速基准 [rpm]（常 10000）
// [OUT ] rContactMpa  : REAL                 ｜ 实际接触压强 [MPa]
// [OUT ] rNeedMpa     : REAL                 ｜ 转速修正后的需求 [MPa]
// [OUT ] bContactOk   : BOOL                 ｜ TRUE = 满足
// 计算口径 / formula:
//   实际 = 夹紧力 / 面积（N/mm² 即 MPa）
//   需求 = rBaseMpa × (1 + 0.5 × (rpm/rSpeedRef)²)
//   合格 = 实际 ≥ 需求
// 调用示例 / usage:
//   bOk := FC_DL_McToolHolderTaperContact(rClampForceN := 18000.0, rTaperAreaMm2 := 1500.0,
//           rRpm := 12000.0, rBaseMpa := 12.0, rSpeedRef := 10000.0,
//           rContactMpa => rC, rNeedMpa => rN, bContactOk => bOk);
//     // 实际 12 MPa，12000 rpm 需求 20.6 MPa → 不合格（需降速或换刀柄）
// 扫描周期 / scan: 换刀柄/换刀杆或转速变更时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McToolHolderTaperContact : REAL
VAR_INPUT
    rClampForceN  : REAL;  // 夹紧力 [N]
    rTaperAreaMm2 : REAL;  // 接触面积 [mm^2]
    rRpm          : REAL;  // 转速 [rpm]
    rBaseMpa      : REAL;  // 静态需求 [MPa]
    rSpeedRef     : REAL;  // 转速基准 [rpm]
END_VAR
VAR_OUTPUT
    rContactMpa   : REAL;  // 实际压强 [MPa]
    rNeedMpa      : REAL;  // 需求压强 [MPa]
    bContactOk    : BOOL;  // 合格
END_VAR
VAR CONSTANT
    DL_K   : REAL := 0.5;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rRatio : REAL;
END_VAR

rContactMpa := 0.0;
rNeedMpa := 0.0;
bContactOk := FALSE;

IF rTaperAreaMm2 > DL_EPS THEN
    // 段 1｜实际接触压强
    rContactMpa := rClampForceN / rTaperAreaMm2;
    // 段 2｜转速修正需求
    rRatio := 0.0;
    IF rSpeedRef > DL_EPS THEN
        rRatio := rRpm / rSpeedRef;
    END_IF;
    rNeedMpa := rBaseMpa * (1.0 + DL_K * rRatio * rRatio);
    // 段 3｜判定
    IF rContactMpa >= rNeedMpa THEN
        bContactOk := TRUE;
    END_IF;
END_IF;
FC_DL_McToolHolderTaperContact := rContactMpa;

END_FUNCTION
