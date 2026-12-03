(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingPorosityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 结构指标）
 * 功能 (Function)       : 涂布纸表观密度、孔隙率与相对透气指数的换算。这三个量
 *                         在质检报告上并列出现，但只有"定量 + 厚度"是直接测得的，
 *                         其余都是折算——折算里最容易错的是单位：
 *                         定量 g/m² 除以厚度 µm，数值上恰好等于表观密度 g/cm³
 *                         （因为 1 m² 铺 1 µm 厚正好是 1 cm³ 的体积），不需要
 *                         再乘除任何 1000。凡是"定量/厚度再补个系数"的写法，
 *                         结果会差三个数量级，而这种错在数值上仍"看着像个数"，
 *                         只有跟实测密度一比才暴露。
 *                         孔隙率 = 1 − 表观密度/纤维真密度；涂布纸的纤维真密度
 *                         取 1.5 g/cm³（纤维素 1.55、加填料后略降），这一取值
 *                         必须与实验室口径一致，否则孔隙率系统性偏移。
 *                         相对透气指数用 Kozeny-Carman 的 φ³/(1−φ)² 结构因子，
 *                         只给无量纲相对值——绝对透气度需要比表面积与曲折度，
 *                         本件不猜这两个量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》纸页结构与
 *                         透气性章、Kozeny-Carman 孔隙流关系；单位自洽推导为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 定量 g/m²，厚度 µm，密度 g/cm³，孔隙率 %。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBasisGsm        : REAL ｜ 成品定量 g/m²
// [IN   ] rCaliperUm       : REAL ｜ 厚度 µm
// [IN   ] rFiberDensity    : REAL ｜ 纤维真密度 g/cm³（常 1.5）
// [IN   ] rCoatGsm         : REAL ｜ 涂布量 g/m²（用于涂层占厚估算）
// [OUT  ] rAppDensityGcm3  : REAL ｜ 表观密度 g/cm³
// [OUT  ] rPorosityPct     : REAL ｜ 孔隙率 %
// [OUT  ] rPermIndex       : REAL ｜ 相对透气指数（无量纲，越大越透气）
// [OUT  ] rCoatThickUm     : REAL ｜ 涂层厚度估算 µm
// [OUT  ] nLevel           : INT  ｜ 0 正常 1 致密/过松 2 入参非法
// [OUT  ] bBad             : BOOL ｜ 入参非法
// [RET  ] 孔隙率 %         : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   表观密度 g/cm³ = 定量 g/m² ÷ 厚度 µm（数值自洽，不再补系数）
//   孔隙率 % = (1 − 表观密度/纤维真密度) × 100
//   相对透气指数 = φ³/(1−φ)²
//   涂层厚度 µm ≈ 涂布量 ÷ 涂层密度（取表观密度作近似）
// 调用示例 / usage:
//   rP := FC_DL_PaperCoatingPorosityCalc(rBasisGsm := 105.0, rCaliperUm := 96.0,
//           rFiberDensity := 1.5, rCoatGsm := 22.0,
//           rAppDensityGcm3 => rAd, rPorosityPct => rPp, rPermIndex => rPi,
//           rCoatThickUm => rCt, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（按卷抽检，30~60 s 或事件触发）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  无开方与指数，纯四则
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingPorosityCalc : REAL
VAR_INPUT
    rBasisGsm     : REAL;   // 定量 [g/m2] / Basis weight [g/m2]
    rCaliperUm    : REAL;   // 厚度 [um] / Caliper [um]
    rFiberDensity : REAL;   // 纤维真密度 [g/cm3] / Fiber true density [g/cm3]
    rCoatGsm      : REAL;   // 涂布量 [g/m2] / Coat weight [g/m2]
END_VAR
VAR_OUTPUT
    rAppDensityGcm3 : REAL;   // 表观密度 [g/cm3] / Apparent density [g/cm3]
    rPorosityPct    : REAL;   // 孔隙率 [%] / Porosity [%]
    rPermIndex      : REAL;   // 透气指数 [-] / Permeability index
    rCoatThickUm    : REAL;   // 涂层厚度 [um] / Coating thickness [um]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR
    rPhi  : REAL;   // 孔隙率小数 [-] / Porosity fraction
    rOneM : REAL;   // 1−φ [-] / One minus porosity
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_PHI_HI: REAL := 0.95;     // 孔隙率上闸 [-] / Porosity ceiling
    DL_PHI_LO: REAL := 0.20;     // 孔隙率下闸 [-] / Porosity floor
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingPorosityCalc := -1.0;
rAppDensityGcm3 := 0.0;
rPorosityPct := 0.0;
rPermIndex := 0.0;
rCoatThickUm := 0.0;
nLevel := 0;
bBad := FALSE;
rPhi := 0.0;
rOneM := 1.0;

// 段 2｜非有限拦截
IF NOT (rBasisGsm > -DL_BIG AND rBasisGsm < DL_BIG)
   OR NOT (rCaliperUm > -DL_BIG AND rCaliperUm < DL_BIG)
   OR NOT (rFiberDensity > -DL_BIG AND rFiberDensity < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCoatGsm > -DL_BIG AND rCoatGsm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBasisGsm <= DL_EPS) OR (rCaliperUm <= DL_EPS) THEN
    bBad := TRUE;   // 定量或厚度为零，密度无定义
    nLevel := 2;
    RETURN;
END_IF;
IF (rFiberDensity < 1.0) OR (rFiberDensity > 2.0) THEN
    bBad := TRUE;   // 纤维真密度越界（多在 1.5 附近），1.0 以下即量纲错
    nLevel := 2;
    RETURN;
END_IF;
IF (rCoatGsm < 0.0) OR (rCoatGsm > rBasisGsm) THEN
    bBad := TRUE;   // 涂布量大于总定量，数据自相矛盾
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜表观密度（g/m2 ÷ um 数值即 g/cm3，严禁再补 1000）
rAppDensityGcm3 := rBasisGsm / rCaliperUm;
IF rAppDensityGcm3 > rFiberDensity THEN
    bBad := TRUE;   // 表观密度大于真密度：厚度测薄或定量测厚，必有一错
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜孔隙率
rPhi := 1.0 - rAppDensityGcm3 / rFiberDensity;
rPorosityPct := rPhi * 100.0;
IF rPhi <= DL_PHI_LO THEN
    nLevel := 1;    // 过于致密：压光过度或涂布量过高，印刷吸墨差
ELSIF rPhi >= DL_PHI_HI THEN
    nLevel := 1;    // 过于疏松：厚度异常或压光不足，强度与平滑度双降
END_IF;

// 段 6｜相对透气指数（φ→1 时 1−φ 趋零，先截上闸再算）
rOneM := 1.0 - rPhi;
IF rOneM < (1.0 - DL_PHI_HI) THEN
    rOneM := 1.0 - DL_PHI_HI;
END_IF;
rPermIndex := rPhi * rPhi * rPhi / (rOneM * rOneM);

// 段 7｜涂层厚度估算（涂层密度以表观密度近似，仅作量级参考）
rCoatThickUm := rCoatGsm / rAppDensityGcm3;

FC_DL_PaperCoatingPorosityCalc := rPorosityPct;
END_FUNCTION
