(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeBulkingIndexJudge
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·污泥膨胀
 * 功能 (Function)       :
 *   由 SV30（30 分钟沉降体积）与 MLSS 算 SVI，并结合 F/M 比给出膨胀分级与成因倾向。
 *   SVI = SV30(mL/L) × 1000 / MLSS(mg/L)   [mL/g]
 *   分级（活性污泥法通行判据）：<100 沉降良好｜100~150 正常｜150~200 轻度膨胀｜>200 重度膨胀。
 *   为什么还要 F/M：SVI 单独看会误判两类工况——
 *     低 F/M（<0.15）时 SVI 偏高往往是"低负荷丝状菌膨胀"，此时减泥、加营养；
 *     高 F/M（>0.5）时 SVI 偏高是"粘性膨胀/非丝状"，此时该降负荷而不是排泥。
 *   两者处置方向相反，只报一个 SVI 数字等于让运行人员赌方向。
 *   本件输出 nCause 倾向码（1 低负荷丝状 2 高负荷粘性 3 缺氮磷 0 不明确）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014
 *                         第 6.6 节与《活性污泥法工艺控制》SVI/F/M 判据表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只判级，不给处置动作；MLSS=0 时判无效而非除零
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fSv30  : REAL ｜ 30 分钟沉降体积百分比 mL/L（0..1000，常见 100..400）
// [IN ] fMlss  : REAL ｜ 混合液悬浮固体 mg/L（500..8000）
// [IN ] fFm    : REAL ｜ 食微比 kgBOD/kgMLSS·d（0.02..1.5）
// [IN ] fBodIn : REAL ｜ 进水 BOD5 mg/L（用于缺氮磷倾向的辅助判定，可为 0）
// [IN ] fNIn   : REAL ｜ 进水总氮 mg/L（同上，可为 0）
// [OUT] fSvi   : REAL ｜ 污泥容积指数 mL/g
// [OUT] nTier  : INT ｜ 0 良好 1 正常 2 轻度膨胀 3 重度膨胀
// [OUT] nCause : INT ｜ 0 不明确 1 低负荷丝状 2 高负荷粘性 3 营养比失衡
// [OUT] bNutriRatioWarn : BOOL｜ BOD:N < 100:5（缺氮，易诱发丝状菌）
// [OUT] bOk    : BOOL｜ 输入有效
// 计算口径 / formula: fSvi = fSv30×1000/fMlss；
//                     营养比判据：fNIn×100/fBodIn < 5 视为缺氮
// 调用示例 / usage:
//   bOk := FC_DL_SludgeBulkingIndexJudge(fSv30 := 280.0, fMlss := 3200.0, fFm := 0.12,
//            fBodIn := 180.0, fNIn := 22.0, fSvi => fS, nTier => nT, nCause => nC,
//            bNutriRatioWarn => bNr, bOk => bK);
//   // 280/3.2=87.5 mL/g → 良好；但 F/M 0.12 偏低，若后续 SVI 上升应优先查丝状菌
// 扫描周期 / scan:  每班或每日一次（沉降试验节奏）；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SludgeBulkingIndexJudge : BOOL
VAR_INPUT
    fSv30  : REAL;
    fMlss  : REAL;
    fFm    : REAL;
    fBodIn : REAL;
    fNIn   : REAL;
END_VAR
VAR_OUTPUT
    fSvi  : REAL;
    nTier : INT;
    nCause : INT;
    bNutriRatioWarn : BOOL;
    bOk   : BOOL;
END_VAR

fSvi  := 0.0;
nTier := 0;
nCause := 0;
bNutriRatioWarn := FALSE;
bOk   := FALSE;

// 段 1｜有效域：MLSS 必须 > 0（除零防线），SV30 上限 1000 是量筒满量程
IF (fMlss < 100.0) OR (fMlss > 15000.0) THEN
    FC_DL_SludgeBulkingIndexJudge := FALSE;
    RETURN;
END_IF;
IF (fSv30 < 0.0) OR (fSv30 > 1000.0) THEN
    FC_DL_SludgeBulkingIndexJudge := FALSE;
    RETURN;
END_IF;
IF (fFm < 0.0) OR (fFm > 2.0) THEN
    FC_DL_SludgeBulkingIndexJudge := FALSE;
    RETURN;
END_IF;

// 段 2｜SVI
fSvi := (fSv30 * 1000.0) / fMlss;

// 段 3｜分级
IF fSvi < 100.0 THEN
    nTier := 0;
ELSIF fSvi < 150.0 THEN
    nTier := 1;
ELSIF fSvi < 200.0 THEN
    nTier := 2;
ELSE
    nTier := 3;
END_IF;

// 段 4｜成因倾向：仅在膨胀档位下判，正常档不猜成因（避免误导处置）
IF nTier >= 2 THEN
    IF fFm < 0.15 THEN
        nCause := 1;                   // 低负荷 → 丝状菌竞争优势
    ELSIF fFm > 0.50 THEN
        nCause := 2;                   // 高负荷 → 粘性膨胀
    ELSE
        nCause := 0;
    END_IF;
    // 营养比：BOD:N 低于 100:5 时丝状菌易占优；两值均为 0 说明未配仪表，不判
    IF (fBodIn > 1.0) AND (fNIn >= 0.0) THEN
        IF (fNIn * 100.0) < (fBodIn * 5.0) THEN
            bNutriRatioWarn := TRUE;
            IF nCause = 0 THEN
                nCause := 3;
            END_IF;
        END_IF;
    END_IF;
END_IF;

bOk := TRUE;
FC_DL_SludgeBulkingIndexJudge := TRUE;
END_FUNCTION
