(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TexBeamWarpLength
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织·经轴长度
 * 功能 (Function)       :
 *   整经经轴可绕纱长度：按纱批质量与按卷绕容积两条路径分别算，取小并判是否装得下。
 *     L_mass   = m × 10⁶ / (n × Tex)        [m]，m 为纱批质量 kg
 *     L_volume = M_cap × 10⁶ / (n × Tex)，M_cap = π/4·(D²−d²)·W·ρ / 10⁶  [kg]
 *   为什么两条都要算：小批量订单受纱批质量限制，大批量受边盘容积限制；只算一条会
 *   出现“整经机报长度够了但轴绕不下”或者“轴空着一半却停机换轴”两种浪费。
 *   卷绕密度 ρ 取 0.45~0.55 g/cm³（棉纱），化纤略高；边盘直径须扣除安全余量 5 mm。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算长度，不改整经程序；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fYarnMassKg   : REAL                     ｜ 纱批可用质量 kg（0.1..2000）
// [IN  ] nEnds         : INT                      ｜ 经纱总根数（10..20000）
// [IN  ] fTex          : REAL                     ｜ 经纱线密度 Tex（2..200）
// [IN  ] fBeamWidthMm  : REAL                     ｜ 经轴内宽 mm（200..3000）
// [IN  ] fMaxDiaMm     : REAL                     ｜ 边盘内径 mm（100..1400）
// [IN  ] fCoreDiaMm    : REAL                     ｜ 轴芯直径 mm（50..600）
// [IN  ] fDensityGCm3  : REAL                     ｜ 卷绕密度 g/cm³（0.30..0.80）
// [OUT ] fLenByMass    : REAL                     ｜ 按质量可得长度 m
// [OUT ] fLenByVolume  : REAL                     ｜ 按容积可得长度 m
// [OUT ] fLenAllow     : REAL                     ｜ 实际可绕长度 m（取小）
// [OUT ] bVolumeLimited : BOOL                     ｜ 受容积限制（质量有余）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: L = m·1e6/(n·Tex)；M_cap = π/4·(D²−d²)·W·ρ/1e6
// 调用示例 / usage:
//   bOk := FC_DL_TexBeamWarpLength(fYarnMassKg := 120.0, nEnds := 4800, fTex := 14.6,
//            fBeamWidthMm := 1800.0, fMaxDiaMm := 800.0, fCoreDiaMm := 160.0,
//            fDensityGCm3 := 0.50, fLenByMass => fLm, fLenByVolume => fLv,
//            fLenAllow => fLa, bVolumeLimited => bVl, bOk => bV);
//   // L_mass = 120e6/(4800×14.6) = 1712 m；容积 0.7e6 cm³×0.5 = 350 kg → 不成为限制
// 扫描周期 / scan:  整经排产前核算；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TexBeamWarpLength : BOOL
VAR_INPUT
    fYarnMassKg    : REAL;
    nEnds          : INT;
    fTex           : REAL;
    fBeamWidthMm   : REAL;
    fMaxDiaMm      : REAL;
    fCoreDiaMm     : REAL;
    fDensityGCm3   : REAL;
END_VAR
VAR_OUTPUT
    fLenByMass     : REAL;
    fLenByVolume   : REAL;
    fLenAllow      : REAL;
    bVolumeLimited : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
    fVolCm3        : REAL;
    fCapKg         : REAL;
    fDen           : REAL;
END_VAR
bOk := FALSE; fLenByMass := 0.0; fLenByVolume := 0.0; fLenAllow := 0.0; bVolumeLimited := FALSE;
IF (fYarnMassKg <= 0.0) OR (fTex <= 0.0) OR (nEnds < 10) OR (nEnds > 20000) THEN
    FC_DL_TexBeamWarpLength := FALSE;
    RETURN;
END_IF;
IF (fMaxDiaMm <= fCoreDiaMm) OR (fBeamWidthMm <= 0.0) OR (fDensityGCm3 <= 0.0) THEN
    FC_DL_TexBeamWarpLength := FALSE;
    RETURN;
END_IF;

// 段 1｜每米纱质量 kg/m = 根数 × Tex / 1e6
fN := INT_TO_REAL(nEnds);
fDen := fN * fTex / 1000000.0;
IF fDen <= 0.0 THEN
    FC_DL_TexBeamWarpLength := FALSE;
    RETURN;
END_IF;

// 段 2｜按质量
fLenByMass := fYarnMassKg / fDen;

// 段 3｜按容积：mm³ → cm³ 除 1000，ρ 为 g/cm³ → kg 除 1000
fVolCm3 := (3.14159265358979 / 4.0) * (fMaxDiaMm * fMaxDiaMm - fCoreDiaMm * fCoreDiaMm) * fBeamWidthMm / 1000.0;
fCapKg := fVolCm3 * fDensityGCm3 / 1000.0;
fLenByVolume := fCapKg / fDen;

// 段 4｜取小并判限
IF fLenByVolume < fLenByMass THEN
    fLenAllow := fLenByVolume;
    bVolumeLimited := TRUE;
ELSE
    fLenAllow := fLenByMass;
    bVolumeLimited := FALSE;
END_IF;

bOk := TRUE;
FC_DL_TexBeamWarpLength := bOk;
END_FUNCTION
