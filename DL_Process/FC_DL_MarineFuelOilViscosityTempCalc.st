(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineFuelOilViscosityTempCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·燃油处理
 * 功能 (Function)       :
 *   燃油粘度—温度换算（Walther 双对数式，ASTM D341 同源）。
 *     ln(ln(ν+0.7)) = A·ln(T) + B
 *   两点定标（50 ℃ 与 100 ℃ 运动粘度）求 A、B，再外推到任意温度。
 *   为什么不用简单指数式：重油在 50→150 ℃ 区间粘度掉两个数量级，
 *   指数式在两端误差 >30%，会让进机粘度落在 10~15 cSt 窗口之外而拉缸。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : T 用绝对温度 K；ν 为运动粘度 cSt；两点定标值须来自化验单
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fV50           : REAL                     ｜ 50 ℃ 运动粘度 cSt（10..700）
// [IN  ] fV100          : REAL                     ｜ 100 ℃ 运动粘度 cSt（5..100）
// [IN  ] fTempC         : REAL                     ｜ 目标温度 ℃（30..160）
// [OUT ] fViscCst       : REAL                     ｜ 该温度下粘度 cSt
// [OUT ] bOk            : BOOL                     ｜ 定标值合法
// [LOC ] fA             : REAL                     ｜ Walther 斜率
// [LOC ] fB             : REAL                     ｜ Walther 截距
// [LOC ] fL1            : REAL                     ｜ ln(ln(ν50+0.7))
// [LOC ] fL2            : REAL                     ｜ ln(ln(ν100+0.7))
// [LOC ] fT1            : REAL                     ｜ ln(323.15)
// [LOC ] fT2            : REAL                     ｜ ln(373.15)
// [LOC ] fLx            : REAL                     ｜ 目标温度处对数值
// 计算口径 / formula:
//   ln(ln(ν+0.7)) = A·ln(T)+B，由 (50℃,ν50) 与 (100℃,ν100) 定标
// 调用示例 / usage:
//   r := FC_DL_MarineFuelOilViscosityTempCalc(fV50 := 180.0, fV100 := 20.0, fTempC := 80.0,
//                fViscCst => 40.7868, bOk => TRUE);
//   // ν50=180、ν100=20 cSt → 80 ℃ 约 40.9 cSt → fViscCst=40.7868；bOk=TRUE
// 扫描周期 / scan:  事件触发（温度变化 >2 ℃ 或每 5 min）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineFuelOilViscosityTempCalc : BOOL
VAR_INPUT
    fV50           : REAL                      ;  // 50 ℃ 运动粘度 cSt（10..700） / viscosity at 50C
    fV100          : REAL                      ;  // 100 ℃ 运动粘度 cSt（5..100） / viscosity at 100C
    fTempC         : REAL                      ;  // 目标温度 ℃（30..160） / target temperature
END_VAR
VAR_OUTPUT
    fViscCst       : REAL                      ;  // 该温度下粘度 cSt / viscosity
    bOk            : BOOL                      ;  // 定标值合法 / calibration valid
END_VAR
VAR
    fA             : REAL                      ;  // Walther 斜率 / slope
    fB             : REAL                      ;  // Walther 截距 / intercept
    fL1            : REAL                      ;  // ln(ln(ν50+0.7)) / log-log v50
    fL2            : REAL                      ;  // ln(ln(ν100+0.7)) / log-log v100
    fT1            : REAL                      ;  // ln(323.15) / ln T50
    fT2            : REAL                      ;  // ln(373.15) / ln T100
    fLx            : REAL                      ;  // 目标温度处对数值 / log-log at target
END_VAR
VAR CONSTANT
    K50                       : REAL     := 323.15           ;  // 50 ℃ 绝对温度 K / T at 50C
    K100                      : REAL     := 373.15           ;  // 100 ℃ 绝对温度 K / T at 100C
    OFFSET_CST                : REAL     := 0.7              ;  // Walther 偏置 cSt / Walther offset
END_VAR
bOk := (fV50 > 0.7) AND (fV100 > 0.7) AND (fV50 > fV100) AND (fTempC > -273.0);
IF NOT bOk THEN
    fViscCst := 0.0;
    FC_DL_MarineFuelOilViscosityTempCalc := FALSE;
    RETURN;
END_IF;

// 双对数变换
fL1 := LN(LN(fV50 + 0.7));
fL2 := LN(LN(fV100 + 0.7));
fT1 := LN(323.15);
fT2 := LN(373.15);

// 斜率与截距
fA := (fL2 - fL1) / (fT2 - fT1);
fB := fL1 - fA * fT1;

// 外推到目标温度
fLx := fA * LN(fTempC + 273.15) + fB;
fViscCst := EXP(EXP(fLx)) - 0.7;
IF fViscCst < 0.0 THEN fViscCst := 0.0; END_IF;

FC_DL_MarineFuelOilViscosityTempCalc := TRUE;
END_FUNCTION
