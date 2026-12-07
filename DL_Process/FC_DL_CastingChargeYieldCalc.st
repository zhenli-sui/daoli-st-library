(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingChargeYieldCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造熔炼配料
 * 功能 (Function)       :
 *   按目标出钢量与各炉料的收得率反算投料量。铸造车间的“配料单”向来按
 *   出钢量倒推，不是按投料量正推：废钢氧化烧损 3%~8%，回炉料 1%~3%，
 *   直接按比例乘出钢量会导致**永远欠铁水**，且越接近满炉越明显。
 *   ② 比例之和必须校验到 100%±0.5，超出即配方错，不允许内部归一化 ——
 *      归一化会把录入错误（如 90/10 写少一位）洗成“看起来正常”的配方。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 5 卷
 *                         （熔炼）第 2 章炉料配比与收得率；GB/T 5611 铸造术语
 *                         第 4.3 节（收得率、烧损率定义）；中频炉操作规程典型值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 比例与收得率均按 % / 小数，索引 1=废钢 2=生铁 3=回炉料
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rTapKg      : 目标出钢量 kg（含浇注余量）
//   aRatioPct   : 三档炉料占比 %，三者之和应为 100
//   aYieldPct   : 各档收得率 %（废钢 92..97、生铁 98..99.5、回炉料 97..99）
// 输出：
//   aMassKg     : 各档实际投料量 kg
//   rTotalKg    : 投料总量 kg（必然大于 rTapKg，差额即烧损）
//   rRatioSum   : 比例合计（供核对，不等于 100 时 nErr=2）
// 计算口径 / formula:
//   各档出钢贡献 = 投料 × 收得率；按比例分配出钢量：
//   mass_i = (rTapKg × ratio_i/100) / (yield_i/100)
// 调用示例 / usage:
//   bOk := FC_DL_CastingChargeYieldCalc(rTapKg := 5000.0,
//            aRatioPct := aR, aYieldPct := aY, aMassKg => aM, rTotalKg => rT);
// 扫描周期 / 每炉次配料时算一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingChargeYieldCalc : BOOL
VAR_INPUT
    rTapKg    : REAL;
    aRatioPct : ARRAY[1..3] OF REAL;
    aYieldPct : ARRAY[1..3] OF REAL;
END_VAR
VAR_OUTPUT
    aMassKg   : ARRAY[1..3] OF REAL;
    rTotalKg  : REAL;
    rRatioSum : REAL;
    nErr      : INT;   // 0 正常 / 1 出钢量非法 / 2 比例合计不为 100 / 3 收得率非法 / 4 比例出现负值
END_VAR
VAR
    i : INT;
END_VAR

// 段 1｜预置
rTotalKg := 0.0;
rRatioSum := 0.0;
nErr := 0;
FOR i := 1 TO 3 DO
    aMassKg[i] := 0.0;
END_FOR;

// 段 2｜守卫
IF (rTapKg <= 0.0) OR (rTapKg > 200000.0) THEN
    nErr := 1;
    FC_DL_CastingChargeYieldCalc := FALSE;
    RETURN;
END_IF;
FOR i := 1 TO 3 DO
    IF aRatioPct[i] < 0.0 THEN
        nErr := 4;
        FC_DL_CastingChargeYieldCalc := FALSE;
        RETURN;
    END_IF;
    IF (aYieldPct[i] <= 50.0) OR (aYieldPct[i] > 100.0) THEN
        nErr := 3;
        FC_DL_CastingChargeYieldCalc := FALSE;
        RETURN;
    END_IF;
    rRatioSum := rRatioSum + aRatioPct[i];
END_FOR;
IF (rRatioSum < 99.5) OR (rRatioSum > 100.5) THEN
    nErr := 2;
    FC_DL_CastingChargeYieldCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜按收得率反算投料
FOR i := 1 TO 3 DO
    aMassKg[i] := (rTapKg * aRatioPct[i] / 100.0) / (aYieldPct[i] / 100.0);
    rTotalKg := rTotalKg + aMassKg[i];
END_FOR;
FC_DL_CastingChargeYieldCalc := TRUE;
END_FUNCTION
