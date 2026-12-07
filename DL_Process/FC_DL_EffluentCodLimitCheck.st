(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EffluentCodLimitCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·出水达标
 * 功能 (Function)       :
 *   出水三项指标（COD / 氨氮 / 总磷）相对排放限值的裕度核算与预警分级。
 *   为什么不用"超没超"而用"裕度"：排放考核看的是日均值与超标次数，
 *   等到测出超标再动作已经晚了。裕度给的是"还有多少余量可以消耗"，
 *   配合趋势就能在越线前调工艺（加大回流、补碳源、减负荷）。
 *   三个工程细节：
 *     ① 裕度用相对值（%）而非绝对值 —— 限值 30 与限值 500 的 5 mg/L 意义完全不同；
 *     ② 同时给出"预测越线时间"：按当前小时变化率外推，比单点裕度更能驱动动作；
 *     ③ 三项中最紧的一项决定整体等级，并单独输出 nWorstItem 便于定位。
 *   注意：本件只做判据，不含任何"稀释/旁路"建议——那是违规操作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 18918《城镇污水处理厂
 *                         污染物排放标准》表 1 一级 A 限值与自行监测技术指南
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 限值由调用方给出（不同地区/行业标准不同），不内置默认值
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fCod    : REAL ｜ 出水 COD mg/L
// [IN ] fNh3    : REAL ｜ 出水氨氮 mg/L
// [IN ] fTp     : REAL ｜ 出水总磷 mg/L
// [IN ] fCodLim : REAL ｜ COD 限值 mg/L（如一级 A 为 50）
// [IN ] fNh3Lim : REAL ｜ 氨氮限值 mg/L（如一级 A 为 5）
// [IN ] fTpLim  : REAL ｜ 总磷限值 mg/L（如一级 A 为 0.5）
// [IN ] fCodRate: REAL ｜ COD 小时变化率 mg/L·h（外推用，可为 0）
// [OUT] fCodMargin : REAL ｜ COD 裕度 %（负=已超）
// [OUT] fNh3Margin : REAL ｜ 氨氮裕度 %
// [OUT] fTpMargin  : REAL ｜ 总磷裕度 %
// [OUT] fMinMargin : REAL ｜ 三项最小裕度 %
// [OUT] nWorstItem : INT ｜ 1 COD 2 氨氮 3 总磷（最紧项）
// [OUT] fHoursToLimit : REAL ｜ 按 COD 变化率外推到限值的小时数（≤0 或不可推时为 -1）
// [OUT] nTier   : INT ｜ 0 安全(≥30%) 1 关注(10~30%) 2 预警(0~10%) 3 已超
// [OUT] bOk     : BOOL｜ 输入有效
// 计算口径 / formula: Margin = (Lim − Act)/Lim×100；HoursToLimit = (Lim−Act)/max(fCodRate,ε)
// 调用示例 / usage:
//   bOk := FC_DL_EffluentCodLimitCheck(fCod := 38.0, fNh3 := 0.8, fTp := 0.32,
//            fCodLim := 50.0, fNh3Lim := 5.0, fTpLim := 0.5, fCodRate := 1.5,
//            fCodMargin => fCm, fNh3Margin => fNm, fTpMargin => fTm, fMinMargin => fMm,
//            nWorstItem => nW, fHoursToLimit => fH, nTier => nT, bOk => bK);
//   // COD 裕度 24%，总磷 36%，最紧为 COD；按 1.5 mg/L·h 外推 8 h 后越线
// 扫描周期 / scan:  每小时（与在线仪更新同步）；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EffluentCodLimitCheck : BOOL
VAR_INPUT
    fCod    : REAL;
    fNh3    : REAL;
    fTp     : REAL;
    fCodLim : REAL;
    fNh3Lim : REAL;
    fTpLim  : REAL;
    fCodRate : REAL;
END_VAR
VAR_OUTPUT
    fCodMargin : REAL;
    fNh3Margin : REAL;
    fTpMargin  : REAL;
    fMinMargin : REAL;
    nWorstItem : INT;
    fHoursToLimit : REAL;
    nTier      : INT;
    bOk        : BOOL;
END_VAR
VAR
    fRoom : REAL;
END_VAR

fCodMargin := 0.0;
fNh3Margin := 0.0;
fTpMargin  := 0.0;
fMinMargin := 0.0;
nWorstItem := 0;
fHoursToLimit := -1.0;
nTier := 0;
bOk := FALSE;

// 段 1｜有效域：限值必须为正（除零防线），实测值非负
IF (fCodLim <= 0.0) OR (fNh3Lim <= 0.0) OR (fTpLim <= 0.0) THEN
    FC_DL_EffluentCodLimitCheck := FALSE;
    RETURN;
END_IF;
IF (fCod < 0.0) OR (fNh3 < 0.0) OR (fTp < 0.0) THEN
    FC_DL_EffluentCodLimitCheck := FALSE;
    RETURN;
END_IF;

// 段 2｜三项裕度（%）
fCodMargin := ((fCodLim - fCod) * 100.0) / fCodLim;
fNh3Margin := ((fNh3Lim - fNh3) * 100.0) / fNh3Lim;
fTpMargin  := ((fTpLim - fTp) * 100.0) / fTpLim;

// 段 3｜最紧项：取最小裕度
fMinMargin := fCodMargin;
nWorstItem := 1;
IF fNh3Margin < fMinMargin THEN
    fMinMargin := fNh3Margin;
    nWorstItem := 2;
END_IF;
IF fTpMargin < fMinMargin THEN
    fMinMargin := fTpMargin;
    nWorstItem := 3;
END_IF;

// 段 4｜COD 外推：只在"还在涨且未超"时有意义，涨到限值的时间才是可用信息
IF (fCodRate > 0.001) AND (fCod < fCodLim) THEN
    fRoom := fCodLim - fCod;
    fHoursToLimit := fRoom / fCodRate;
ELSE
    fHoursToLimit := -1.0;             // 已超或未在恶化，不给虚假的倒计时
END_IF;

// 段 5｜分级：任一项已超即 3，否则按最紧裕度
IF (fCodMargin < 0.0) OR (fNh3Margin < 0.0) OR (fTpMargin < 0.0) THEN
    nTier := 3;
ELSIF fMinMargin < 10.0 THEN
    nTier := 2;
ELSIF fMinMargin < 30.0 THEN
    nTier := 1;
ELSE
    nTier := 0;
END_IF;

bOk := TRUE;
FC_DL_EffluentCodLimitCheck := TRUE;
END_FUNCTION
