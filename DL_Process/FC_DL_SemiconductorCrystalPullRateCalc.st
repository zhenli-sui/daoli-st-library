(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorCrystalPullRateCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·单晶生长
 * 功能 (Function)       :
 *   直拉单晶提升速率（质量守恒反算）。
 *     v = Q / (ρ · A)     A = π·d²/4
 *   Q 为熔体质量消耗速率 g/min，ρ=2.33 g/cm³（固态硅），d 为晶棒直径。
 *   为什么用质量守恒而不是定时：等径段若按固定速度拉，直径波动 ±2 mm 会让
 *   实际拉速偏差 4%，产生直径突变段，切片后整段报废。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 直径取当前等径段实测均值；Q 由称重系统差分给出
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassRateGpm   : REAL                     ｜ 熔体消耗 g/min（1..2000）
// [IN  ] fDiaMm         : REAL                     ｜ 晶棒直径 mm（50..450）
// [OUT ] fPullMmPerMin  : REAL                     ｜ 提升速率 mm/min
// [OUT ] fAreaCm2       : REAL                     ｜ 截面积 cm²
// [OUT ] bOk            : BOOL                     ｜ 参数合法
// [LOC ] fDcm           : REAL                     ｜ 直径 cm
// 计算口径 / formula:
//   A = π·d²/4；v = Q/(ρ·A)（cm/min）→ mm/min
// 调用示例 / usage:
//   r := FC_DL_SemiconductorCrystalPullRateCalc(fMassRateGpm := 120.0, fDiaMm := 210.0, fPullMmPerMin => 1.487,
//                fAreaCm2 => 346.3606, bOk => TRUE);
//   // 120 g/min、Ø210 mm → 1.487 mm/min → fPullMmPerMin=1.487；fAreaCm2=346.3606；bOk=TRUE
// 扫描周期 / scan:  每 1 s 调用（等径段闭环）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorCrystalPullRateCalc : BOOL
VAR_INPUT
    fMassRateGpm   : REAL                      ;  // 熔体消耗 g/min（1..2000） / mass rate
    fDiaMm         : REAL                      ;  // 晶棒直径 mm（50..450） / crystal diameter
END_VAR
VAR_OUTPUT
    fPullMmPerMin  : REAL                      ;  // 提升速率 mm/min / pull rate
    fAreaCm2       : REAL                      ;  // 截面积 cm² / cross section
    bOk            : BOOL                      ;  // 参数合法 / valid
END_VAR
VAR
    fDcm           : REAL                      ;  // 直径 cm / diameter cm
END_VAR
VAR CONSTANT
    RHO_SI                    : REAL     := 2.33             ;  // 固态硅密度 g/cm³ / silicon density
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
bOk := (fDiaMm > 0.0) AND (fMassRateGpm > 0.0);
IF NOT bOk THEN
    fPullMmPerMin := 0.0;
    fAreaCm2 := 0.0;
    FC_DL_SemiconductorCrystalPullRateCalc := FALSE;
    RETURN;
END_IF;

fDcm := fDiaMm / 10.0;
fAreaCm2 := 3.14159265 * fDcm * fDcm / 4.0;

// cm/min → mm/min
fPullMmPerMin := fMassRateGpm / (2.33 * fAreaCm2) * 10.0;

FC_DL_SemiconductorCrystalPullRateCalc := TRUE;
END_FUNCTION
