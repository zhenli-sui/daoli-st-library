(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorOxideThicknessCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·热氧化
 * 功能 (Function)       :
 *   热氧化层厚（Deal-Grove 线性-抛物线解）。
 *     x² + A·x = B·(t + τ)  →  x = [−A + √(A² + 4B(t+τ))]/2
 *   A、B 由工艺表按温度/气氛查得（干氧/湿氧差别达 10 倍），本件只解方程。
 *   为什么不在件内做 Arrhenius 外推：干氧 B 的激活能随温度段变化，
 *   内置外推在 900 ℃ 以下误差 >25%，会让 20 nm 栅氧做到 15 nm。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : A[µm]、B[µm²/min]、τ[min] 由工艺工程师按炉次给定
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAum           : REAL                     ｜ 线性项系数 A µm（0.01..2）
// [IN  ] fBum2min       : REAL                     ｜ 抛物线系数 B µm²/min（1e-5..1）
// [IN  ] fTimeMin       : REAL                     ｜ 氧化时间 min（1..600）
// [IN  ] fTauMin        : REAL                     ｜ 初始膜修正 τ min（0..120）
// [OUT ] fThickUm       : REAL                     ｜ 氧化层厚 µm
// [OUT ] bOk            : BOOL                     ｜ 参数合法
// [LOC ] fDisc          : REAL                     ｜ 判别式
// 计算口径 / formula:
//   x = (−A + √(A²+4B(t+τ)))/2
// 调用示例 / usage:
//   r := FC_DL_SemiconductorOxideThicknessCalc(fAum := 0.12, fBum2min := 0.008, fTimeMin := 60.0,
//                fTauMin := 5.0, fThickUm => 0.6636, bOk => TRUE);
//   // A=0.12 µm、B=0.008 µm²/min、60 min、τ=5 → 0.664 µm → fThickUm=0.6636；bOk=TRUE
// 扫描周期 / scan:  事件触发（每炉次结束算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorOxideThicknessCalc : BOOL
VAR_INPUT
    fAum           : REAL                      ;  // 线性项系数 A µm（0.01..2） / linear coefficient
    fBum2min       : REAL                      ;  // 抛物线系数 B µm²/min（1e-5..1） / parabolic coefficient
    fTimeMin       : REAL                      ;  // 氧化时间 min（1..600） / oxidation time
    fTauMin        : REAL                      ;  // 初始膜修正 τ min（0..120） / initial film offset
END_VAR
VAR_OUTPUT
    fThickUm       : REAL                      ;  // 氧化层厚 µm / oxide thickness
    bOk            : BOOL                      ;  // 参数合法 / parameters valid
END_VAR
VAR
    fDisc          : REAL                      ;  // 判别式 / discriminant
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
bOk := (fAum > 0.0) AND (fBum2min > 0.0) AND (fTimeMin >= 0.0) AND (fTauMin >= 0.0);
IF NOT bOk THEN
    fThickUm := 0.0;
    FC_DL_SemiconductorOxideThicknessCalc := FALSE;
    RETURN;
END_IF;

fDisc := fAum * fAum + 4.0 * fBum2min * (fTimeMin + fTauMin);
IF fDisc < 0.0 THEN fDisc := 0.0; END_IF;

fThickUm := (-fAum + SQRT(fDisc)) / 2.0;
FC_DL_SemiconductorOxideThicknessCalc := TRUE;
END_FUNCTION
