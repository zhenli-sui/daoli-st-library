(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingEvapLoadCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 干燥负荷）
 * 功能 (Function)       : 涂布后干燥段的蒸发水量与热负荷核算。湿涂布量里除固含
 *                         之外的部分全部要在干燥段蒸发掉，这是涂布机蒸汽与天然气
 *                         消耗的主体（通常占整机 60~80%）。算法本身是三道乘法，
 *                         但两个口径极易搞反：
 *                         一是"湿涂布量"与"干涂布量"混用——用干量算蒸发会漏掉全部
 *                         水分，热负荷直接少一个量级，现场表现就是"算出来 30 万
 *                         kcal 的干燥能力，实际开着还是粘辊"；
 *                         二是热负荷只算潜热不算显热——把水从 20°C 加热到 130°C 的
 *                         显热约 460 kJ/kg，与 2260 kJ/kg 的潜热相比不是小项，
 *                         忽略它会使蒸汽单耗偏低 15~20%，能耗考核指标全部失真。
 *                         热回收（排风二次利用）按比例折减，折减只在净负荷上做，
 *                         不能拿去折减蒸发量——蒸发量由物料平衡决定，与热回收无关。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册·涂布加工纸》干燥
 *                         段物料与热量平衡；水蒸气潜热取 100°C 值 2257 kJ/kg，
 *                         显热按 4.186 kJ/(kg·K) 常数口径。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 涂布量 g/m²，车速 m/min，幅宽 m，温度 °C，热负荷 kW。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWetGsm        : REAL ｜ 湿涂布量 g/m²
// [IN   ] rSolidsPct     : REAL ｜ 涂料固含量 %
// [IN   ] rSpeedMpm      : REAL ｜ 车速 m/min
// [IN   ] rWidthM        : REAL ｜ 涂布幅宽 m
// [IN   ] rInletTempC    : REAL ｜ 进干燥段纸幅温度 °C
// [IN   ] rDryTempC      : REAL ｜ 干燥目标温度 °C（应高于进幅温度）
// [IN   ] rRecoveryPct   : REAL ｜ 热回收折减 %（0~60，排风二次利用）
// [OUT  ] rWaterGsm      : REAL ｜ 需蒸发水量 g/m²
// [OUT  ] rEvapKgH       : REAL ｜ 蒸发速率 kg/h
// [OUT  ] rGrossKw       : REAL ｜ 理论热负荷 kW（潜热+显热）
// [OUT  ] rNetKw         : REAL ｜ 扣热回收后净负荷 kW
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 高负荷 2 入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 净热负荷 kW    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   蒸发水量 g/m² = 湿涂布量 × (1 − 固含/100)
//   面积速率 m²/h = 车速 × 60 × 幅宽
//   蒸发 kg/h = 蒸发水量/1000 × 面积速率
//   毛负荷 kW = 蒸发 kg/h / 3600 × (潜热 + 4.186 × (干燥温度 − 进幅温度))
//   净负荷 kW = 毛负荷 × (1 − 回收率/100)
// 调用示例 / usage:
//   rN := FC_DL_PaperCoatingEvapLoadCalc(rWetGsm := 20.0, rSolidsPct := 62.0,
//           rSpeedMpm := 900.0, rWidthM := 4.2, rInletTempC := 45.0,
//           rDryTempC := 130.0, rRecoveryPct := 25.0,
//           rWaterGsm => rWg, rEvapKgH => rEv, rGrossKw => rGr, rNetKw => rNe,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（10~30 s；蒸汽负荷本身惯性大，秒级刷新只会让调节阀抖）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  常数口径比热，变比热工况另件处理
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingEvapLoadCalc : REAL
VAR_INPUT
    rWetGsm      : REAL;   // 湿涂布量 [g/m2] / Wet coat weight [g/m2]
    rSolidsPct   : REAL;   // 固含量 [%] / Solids [%]
    rSpeedMpm    : REAL;   // 车速 [m/min] / Web speed [m/min]
    rWidthM      : REAL;   // 幅宽 [m] / Web width [m]
    rInletTempC  : REAL;   // 进幅温度 [C] / Web inlet temperature [C]
    rDryTempC    : REAL;   // 干燥温度 [C] / Drying temperature [C]
    rRecoveryPct : REAL;   // 热回收 [%] / Heat recovery [%]
END_VAR
VAR_OUTPUT
    rWaterGsm : REAL;   // 蒸发水量 [g/m2] / Water to evaporate [g/m2]
    rEvapKgH  : REAL;   // 蒸发速率 [kg/h] / Evaporation rate [kg/h]
    rGrossKw  : REAL;   // 毛热负荷 [kW] / Gross heat load [kW]
    rNetKw    : REAL;   // 净热负荷 [kW] / Net heat load [kW]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 非法 / Bad
END_VAR
VAR
    rAreaM2h : REAL;   // 面积速率 [m2/h] / Area rate [m2/h]
    rDT      : REAL;   // 温差 [K] / Delta T [K]
    rSpecKJ  : REAL;   // 单位热耗 [kJ/kg] / Specific energy [kJ/kg]
END_VAR
VAR CONSTANT
    DL_BIG     : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS     : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_LATENT  : REAL := 2257.0;   // 汽化潜热 [kJ/kg] / Latent heat [kJ/kg]
    DL_CP_W    : REAL := 4.186;    // 水比热 [kJ/(kg*K)] / Water specific heat
    DL_HI_KW   : REAL := 6000.0;   // 单机高负荷阈值 [kW] / High load threshold
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingEvapLoadCalc := -1.0;
rWaterGsm := 0.0;
rEvapKgH := 0.0;
rGrossKw := 0.0;
rNetKw := 0.0;
nLevel := 0;
bBad := FALSE;
rAreaM2h := 0.0;
rDT := 0.0;
rSpecKJ := 0.0;

// 段 2｜非有限拦截
IF NOT (rWetGsm > -DL_BIG AND rWetGsm < DL_BIG)
   OR NOT (rSolidsPct > -DL_BIG AND rSolidsPct < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rWidthM > -DL_BIG AND rWidthM < DL_BIG)
   OR NOT (rInletTempC > -DL_BIG AND rInletTempC < DL_BIG)
   OR NOT (rDryTempC > -DL_BIG AND rDryTempC < DL_BIG)
   OR NOT (rRecoveryPct > -DL_BIG AND rRecoveryPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rWetGsm <= 0.0) OR (rSpeedMpm <= 0.0) OR (rWidthM <= 0.0) THEN
    bBad := TRUE;   // 无涂布/停机状态不应出负荷数，避免污染吨纸能耗曲线
    nLevel := 2;
    RETURN;
END_IF;
IF (rSolidsPct < 0.0) OR (rSolidsPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rRecoveryPct < 0.0) OR (rRecoveryPct >= 100.0) THEN
    bBad := TRUE;   // 回收 100% 即零负荷，物理上不可能
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜蒸发水量（湿基减固含，不是减干量）
rWaterGsm := rWetGsm * (1.0 - rSolidsPct / 100.0);

// 段 5｜蒸发速率
rAreaM2h := rSpeedMpm * 60.0 * rWidthM;
rEvapKgH := rWaterGsm / 1000.0 * rAreaM2h;

// 段 6｜热负荷：潜热 + 显热（潜热缺项会使单耗偏低约 17%）
rDT := rDryTempC - rInletTempC;
IF rDT < 0.0 THEN
    rDT := 0.0;   // 干燥段温度低于进幅温度时不产生显热需求，不判错
END_IF;
rSpecKJ := DL_LATENT + DL_CP_W * rDT;
rGrossKw := rEvapKgH / 3600.0 * rSpecKJ;

// 段 7｜热回收折减只作用于负荷，不作用于蒸发量
rNetKw := rGrossKw * (1.0 - rRecoveryPct / 100.0);
IF rNetKw > DL_HI_KW THEN
    nLevel := 1;   // 超出单机常规容量，提示分区分担
END_IF;

FC_DL_PaperCoatingEvapLoadCalc := rNetKw;
END_FUNCTION
