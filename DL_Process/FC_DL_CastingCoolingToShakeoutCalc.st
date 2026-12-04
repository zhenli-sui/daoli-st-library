(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingCoolingToShakeoutCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造落砂时机
 * 功能 (Function)       :
 *   铸件在砂箱内冷却到落砂温度所需时间（集总热容模型）：
 *     t = (ρ·V·c)/(h·A) · ln((T0 − T∞)/(Tt − T∞))
 *   用于定落砂节拍与砂箱周转。它与“凝固时间”是两件事：
 *   凝固结束时铸件仍有 1000 °C 以上，落砂要等到 200~400 °C，
 *   两者差 1~2 个数量级，用凝固时间当落砂时间会把砂箱周转算快 10 倍。
 *   ① 单位是最大陷阱：V 按 cm³、A 按 cm² 给，代进 SI 公式前必须各乘 1e-6 / 1e-4，
 *      否则时间会差 1e4 倍（算出来几分钟，实际几小时，现场以为“马上就凉了”）；
 *   ② 对数项要求 T0、Tt 都高于环境温度且 T0 > Tt，任一不成立即返回错误，
 *      不做“取绝对值”式的妥协；
 *   ③ 集总模型要求 Bi = h·L/k < 0.1，厚大件不满足，本件输出 Bi 供判断而不假装适用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Incropera《Fundamentals of
 *                         Heat and Mass Transfer》第 5 章集总热容法（式 5.6）与
 *                         Biot 数判据（第 5.2 节）；《铸造手册》第 5 卷（铸造工艺）
 *                         第 4 章落砂温度与砂箱周转；树脂砂型 h 典型 15~30 W/(m²·K)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；需 LN，REAL 需 IEEE754
 * 接口约定 (Contract)   : 体积 cm³、面积 cm²、温度 °C、导热系数 W/(m·K)
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVolCm3     : 铸件体积 cm³
//   rAreaCm2    : 有效散热表面积 cm²
//   rDensity    : 合金密度 kg/m³（铸铁 7200、铸钢 7800、铝 2700）
//   rCpJKgK     : 比热 J/(kg·K)（铸铁约 500，随温度升高到 700）
//   rHwM2K      : 铸件—砂型等效换热系数 W/(m²·K)（湿砂 20，树脂砂 15，金属型 500+）
//   rT0C        : 凝固结束时的铸件温度 °C
//   rTinfC      : 环境（砂型）温度 °C
//   rTtC        : 目标落砂温度 °C
//   rCondWMK    : 合金导热系数 W/(m·K)（用于 Bi 判据，铸铁约 45）
//   rCharLenM   : 特征长度 m（取 V/A）
// 输出：
//   rTauS    : 时间常数 s
//   rTimeS   : 冷却到落砂温度的时间 s
//   rTimeH   : 同上，小时
//   rBiot    : Biot 数（<0.1 集总模型才成立）
//   bLumpedOk: 集总假设是否成立
// 计算口径 / formula:
//   τ = ρ·V·c/(h·A) ；t = τ·ln((T0−T∞)/(Tt−T∞)) ；Bi = h·L/k
// 调用示例 / usage:
//   bOk := FC_DL_CastingCoolingToShakeoutCalc(rVolCm3 := 1000.0, rAreaCm2 := 600.0,
//            rDensity := 7200.0, rCpJKgK := 500.0, rHwM2K := 20.0, rT0C := 1150.0,
//            rTinfC := 40.0, rTtC := 300.0, rCondWMK := 45.0, rCharLenM := 0.0167,
//            rTimeH => rTH, rBiot => rBi, bLumpedOk => bL);
// 扫描周期 / 工艺设计或换型时算一次；用于节拍排产时按班重算
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingCoolingToShakeoutCalc : BOOL
VAR_INPUT
    rVolCm3   : REAL;
    rAreaCm2  : REAL;
    rDensity  : REAL;
    rCpJKgK   : REAL;
    rHwM2K    : REAL;
    rT0C      : REAL;
    rTinfC    : REAL;
    rTtC      : REAL;
    rCondWMK  : REAL;
    rCharLenM : REAL;
END_VAR
VAR_OUTPUT
    rTauS     : REAL;
    rTimeS    : REAL;
    rTimeH    : REAL;
    rBiot     : REAL;
    bLumpedOk : BOOL;
    nErr      : INT;   // 0 正常 / 1 几何非法 / 2 物性非法 / 3 温度序不成立 / 4 换热系数非法 / 5 特征长度非法
END_VAR
VAR
    rV : REAL;
    rA : REAL;
    rNum : REAL;
    rRatio : REAL;
END_VAR

// 段 1｜预置
rTauS := 0.0;
rTimeS := 0.0;
rTimeH := 0.0;
rBiot := 0.0;
bLumpedOk := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rVolCm3 <= 0.0) OR (rAreaCm2 <= 0.0) THEN
    nErr := 1;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
IF (rDensity <= 100.0) OR (rCpJKgK <= 10.0) OR (rCondWMK <= 0.1) THEN
    nErr := 2;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
IF (rT0C <= rTinfC) OR (rTtC <= rTinfC) OR (rT0C <= rTtC) THEN
    nErr := 3;      // 温度序不成立：不取绝对值糊过去
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
IF (rHwM2K <= 0.0) OR (rHwM2K > 5000.0) THEN
    nErr := 4;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
IF (rCharLenM <= 0.0) OR (rCharLenM > 10.0) THEN
    nErr := 5;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜单位换算（cm³→m³ 1e-6；cm²→m² 1e-4）
rV := rVolCm3 * 0.000001;
rA := rAreaCm2 * 0.0001;

// 段 4｜时间常数与冷却时间
rNum := rDensity * rV * rCpJKgK;
IF (rHwM2K * rA) <= 0.0 THEN
    nErr := 4;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
rTauS := rNum / (rHwM2K * rA);

rRatio := (rT0C - rTinfC) / (rTtC - rTinfC);
IF rRatio <= 1.0 THEN
    nErr := 3;
    FC_DL_CastingCoolingToShakeoutCalc := FALSE;
    RETURN;
END_IF;
rTimeS := rTauS * LN(rRatio);
rTimeH := rTimeS / 3600.0;

// 段 5｜集总假设判据
rBiot := rHwM2K * rCharLenM / rCondWMK;
IF rBiot < 0.1 THEN
    bLumpedOk := TRUE;
END_IF;
FC_DL_CastingCoolingToShakeoutCalc := TRUE;
END_FUNCTION
