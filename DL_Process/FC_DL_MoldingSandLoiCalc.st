(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoldingSandLoiCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造型砂灼烧减量
 * 功能 (Function)       :
 *   型砂灼烧减量（LOI）偏低的补充量核算：由实测 LOI 与目标值差，
 *   按补充料的 LOI 贡献反算每批混砂需加的煤粉/淀粉量。
 *   ① LOI 反映的是**可燃物总量**（煤粉、淀粉、树脂残留、油），
 *      把 LOI 缺口全按煤粉补会过量（煤粉 LOI 约 85%，而淀粉类接近 95%）；
 *   ② 分母必须用补充料自身的 LOI 减掉型砂本底 LOI 的**差值**，
 *      直接用补充料 LOI 会低估补充量（型砂本底 LOI 已有 2%~3%）；
 *   ③ LOI 过高（>6%）会引发气孔与粘砂，本件对上限做硬拦截，
 *      不允许“为补强度而过量加煤粉”的现场习惯。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 4 卷
 *                         （造型材料）第 4 章型砂灼烧减量与有效煤粉；
 *                         GB/T 2684 灼烧减量测定（750 °C 灼烧）；湿型砂 LOI
 *                         典型控制 3.0%~5.5%
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : LOI 按 % 输入；补充量输出为每 100 kg 型砂的 kg 数
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rLoiNow     : 实测灼烧减量 %
//   rLoiTarget  : 目标灼烧减量 %
//   rLoiMax     : 上限 %（超过即报警，典型 6.0）
//   rAddLoiPct  : 补充料自身灼烧减量 %（煤粉 80..90，淀粉 90..97）
//   rSandBatchKg: 单批混砂量 kg
// 输出：
//   rAddPct  : 补充料占型砂质量的 %
//   rAddKg   : 单批补充量 kg
//   bOverLoi : 是否超过上限
//   bNoAdd   : 无需补充（已达标或已超上限）
// 计算口径 / formula:
//   ΔLOI = target − now ；有效贡献 = (addLoi − now)/100
//   add% = ΔLOI / 有效贡献 ；addKg = sandBatch × add% / 100
// 调用示例 / usage:
//   bOk := FC_DL_MoldingSandLoiCalc(rLoiNow := 2.6, rLoiTarget := 4.0,
//            rLoiMax := 6.0, rAddLoiPct := 85.0, rSandBatchKg := 2000.0,
//            rAddKg => rA, bOverLoi => bO);
// 扫描周期 / 每批混砂前算一次（LOI 为抽检项，通常每 2 h 一次）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MoldingSandLoiCalc : BOOL
VAR_INPUT
    rLoiNow      : REAL;
    rLoiTarget   : REAL;
    rLoiMax      : REAL;
    rAddLoiPct   : REAL;
    rSandBatchKg : REAL;
END_VAR
VAR_OUTPUT
    rAddPct  : REAL;
    rAddKg   : REAL;
    bOverLoi : BOOL;
    bNoAdd   : BOOL;
    nErr     : INT;   // 0 正常 / 1 LOI 越界 / 2 目标越界 / 3 上限非法 / 4 补充料 LOI 非法 / 5 批重非法 / 6 补充料无有效贡献
END_VAR
VAR
    rDloi : REAL;
    rEff  : REAL;
END_VAR

// 段 1｜预置
rAddPct := 0.0;
rAddKg := 0.0;
bOverLoi := FALSE;
bNoAdd := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rLoiNow < 0.0) OR (rLoiNow > 12.0) THEN
    nErr := 1;
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;
IF (rLoiTarget <= 0.0) OR (rLoiTarget > 10.0) THEN
    nErr := 2;
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;
IF (rLoiMax <= rLoiTarget) OR (rLoiMax > 15.0) THEN
    nErr := 3;
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;
IF (rAddLoiPct <= 0.0) OR (rAddLoiPct > 100.0) THEN
    nErr := 4;
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;
IF (rSandBatchKg <= 0.0) OR (rSandBatchKg > 50000.0) THEN
    nErr := 5;
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜超上限先拦
IF rLoiNow >= rLoiMax THEN
    bOverLoi := TRUE;
    bNoAdd := TRUE;
    FC_DL_MoldingSandLoiCalc := TRUE;
    RETURN;
END_IF;

// 段 4｜缺口与有效贡献
rDloi := rLoiTarget - rLoiNow;
IF rDloi <= 0.0 THEN
    bNoAdd := TRUE;           // 已达标
    FC_DL_MoldingSandLoiCalc := TRUE;
    RETURN;
END_IF;
rEff := (rAddLoiPct - rLoiNow) / 100.0;
IF rEff <= 0.01 THEN
    nErr := 6;                // 补充料 LOI 不高于本底，加了也没用
    FC_DL_MoldingSandLoiCalc := FALSE;
    RETURN;
END_IF;

// 段 5｜补充量
rAddPct := rDloi / rEff;
rAddKg := rSandBatchKg * rAddPct / 100.0;
FC_DL_MoldingSandLoiCalc := TRUE;
END_FUNCTION
