(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineSpindleThermalGrowthCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         主轴热伸长与补偿量。主轴运转 30~60 分钟后温升趋于稳定，轴向伸长按「线膨胀系数 ×
 *                         有效长度 × 温升」增长；一台 L=600 mm 的钢主轴温升 20 K 即伸长约 138 µm，足以吃掉
 *                         精密件 10 µm 级的公差。现场把它当「漂移」反复手动补刀，其实是可以算出来的确定量。
 *                         本件输出温升、伸长量与反向补偿量（给机床坐标系或刀补用），并按公差给出报警级。
 *                         注意：α 随材料变（钢 11.5e-6、铸铁 10.5e-6、因瓦合金 1.2e-6），不能用缺省值硬套。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机床设计手册》主轴系统热变形章（线膨胀 α 与有效长度口径）、GB/T 17421.1 机床
 *                         检验通则关于热效应试验的温升测量约定；补偿量取反向等值为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 长度 mm，温度 °C，α 1/K，伸长 µm。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpindleLenMm : REAL ｜ 主轴有效长度 mm（前后轴承跨距或测温段长度）
// [IN   ] rTempC        : REAL ｜ 实测温度 °C
// [IN   ] rRefTempC     : REAL ｜ 冷态基准温度 °C（开机前实测，勿用 20 °C 假设）
// [IN   ] rAlpha        : REAL ｜ 线膨胀系数 1/K（钢 11.5E-6）
// [IN   ] rTolUm        : REAL ｜ 允许轴向位置公差 µm
// [OUT  ] rDeltaTK      : REAL ｜ 温升 K
// [OUT  ] rGrowthUm     : REAL ｜ 轴向伸长 µm（正=变长）
// [OUT  ] rCompUm       : REAL ｜ 补偿量 µm（与伸长反号，直接叠加到刀补）
// [OUT  ] nLevel        : INT  ｜ 0 可忽略 1 接近公差 2 超公差
// [OUT  ] bBad          : BOOL ｜ 入参非法
// 计算口径 / formula:
//   ΔT = T − Tref  [K]
//   伸长 = α × L × ΔT × 1000  [µm]（L 以 mm 计，故 ×1000 折 µm，不得再除 1000）
//   补偿 = −伸长（刀补方向与伸长相反）
//   判级：|伸长| > rTolUm → 2；|伸长| > 0.7 × rTolUm → 1
// 调用示例 / usage:
//   rG := FC_DL_MachineSpindleThermalGrowthCalc(rSpindleLenMm := 600.0, rTempC := 46.5,
//           rRefTempC := 26.0, rAlpha := 11.5E-6, rTolUm := 20.0,
//           rDeltaTK => rDT, rGrowthUm => rGr, rCompUm => rCp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 周期扫描（建议 100~500 ms），温升为缓变量，无需更快
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineSpindleThermalGrowthCalc : REAL
VAR_INPUT
    rSpindleLenMm : REAL;   // 主轴有效长度 [mm] / Effective spindle length
    rTempC        : REAL;   // 实测温度 [C] / Measured temperature
    rRefTempC     : REAL;   // 冷态基准 [C] / Cold reference temperature
    rAlpha        : REAL;   // 线膨胀系数 [1/K] / Thermal expansion coefficient
    rTolUm        : REAL;   // 轴向公差 [um] / Axial tolerance
END_VAR
VAR_OUTPUT
    rDeltaTK      : REAL;   // 温升 [K] / Temperature rise
    rGrowthUm     : REAL;   // 伸长 [um] / Thermal growth
    rCompUm       : REAL;   // 补偿量 [um] / Compensation
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_UM   : REAL := 1000.0;   // mm 折 um [-] / mm to um
    DL_NEAR : REAL := 0.7;      // 接近带比例 [-] / Near band ratio
END_VAR

// 段 1｜预置
FC_DL_MachineSpindleThermalGrowthCalc := 0.0;
rDeltaTK := 0.0;
rGrowthUm := 0.0;
rCompUm := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rSpindleLenMm > -DL_BIG AND rSpindleLenMm < DL_BIG)
   OR NOT (rTempC > -DL_BIG AND rTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rRefTempC > -DL_BIG AND rRefTempC < DL_BIG)
   OR NOT (rAlpha > -DL_BIG AND rAlpha < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTolUm > -DL_BIG AND rTolUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rSpindleLenMm <= 0.0) OR (rAlpha <= 0.0) OR (rTolUm <= 0.0) THEN
    bBad := TRUE;    // 长度/系数/公差为零：无法给出有意义的补偿
    RETURN;
END_IF;

// 段 4｜温升与伸长
rDeltaTK := rTempC - rRefTempC;
rGrowthUm := rAlpha * rSpindleLenMm * rDeltaTK * DL_UM;

// 段 5｜反向补偿（冷机时伸长近似为零，补偿亦为零）
rCompUm := -rGrowthUm;

// 段 6｜判级（用绝对值，冷却到基准以下同样会缩短）
IF ABS(rGrowthUm) > rTolUm THEN
    nLevel := 2;    // 已吃掉整个公差带，必须补偿或等温
ELSIF ABS(rGrowthUm) > DL_NEAR * rTolUm THEN
    nLevel := 1;    // 进入七成公差，首件前应确认
END_IF;

FC_DL_MachineSpindleThermalGrowthCalc := rGrowthUm;
END_FUNCTION
