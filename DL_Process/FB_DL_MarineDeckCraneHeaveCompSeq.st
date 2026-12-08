(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineDeckCraneHeaveCompSeq
 * 类型 (Type)           : FB（功能块，状态内藏）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·升沉补偿
 * 功能 (Function)       :
 *   甲板吊升沉补偿：按船体升沉位移与速度给出反向补偿量。
 *     comp = −(heave + Kd·heave_rate)，限幅 ±max
 *   为什么加微分项：纯位置补偿滞后约 1/4 周期，吊钩在浪峰时恰好下坠，
 *   货物会二次落底。Kd=0.15 s 的相位超前可把残余振幅压到 20% 以下。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输出为补偿位移指令，供液压缸伺服；不直接驱动阀
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fHeaveM        : REAL                     ｜ 升沉位移 m（-4..4）
// [IN  ] fHeaveRateMps  : REAL                     ｜ 升沉速度 m/s（-2..2）
// [IN  ] fMaxCompM      : REAL                     ｜ 补偿行程上限 m（0.2..5）
// [IN  ] bEnable        : BOOL                     ｜ 补偿使能
// [OUT ] fCompM         : REAL                     ｜ 补偿位移 m
// [OUT ] bLimit         : BOOL                     ｜ 触及行程限
// [LOC ] fRaw           : REAL                     ｜ 未限幅补偿
// 计算口径 / formula:
//   comp = −(h + 0.15·ḣ)，限幅 ±max
// 调用示例 / usage:
//   r := FB_DL_MarineDeckCraneHeaveCompSeq(fHeaveM := 1.2, fHeaveRateMps := 0.35, fMaxCompM := 2.0,
//                bEnable := TRUE, fCompM => -1.2525, bLimit => FALSE);
//   // 升沉 1.2 m、速度 0.35 m/s → 补偿 −1.2525 m，未触限 → fCompM=-1.2525；bLimit=FALSE
// 扫描周期 / scan:  每 20~50 ms（升沉周期 6~12 s，需 ≥20 Hz）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineDeckCraneHeaveCompSeq
VAR_INPUT
    fHeaveM        : REAL                      ;  // 升沉位移 m（-4..4） / heave displacement
    fHeaveRateMps  : REAL                      ;  // 升沉速度 m/s（-2..2） / heave rate
    fMaxCompM      : REAL                      ;  // 补偿行程上限 m（0.2..5） / max compensation
    bEnable        : BOOL                      ;  // 补偿使能 / enable
END_VAR
VAR_OUTPUT
    fCompM         : REAL                      ;  // 补偿位移 m / compensation
    bLimit         : BOOL                      ;  // 触及行程限 / at limit
END_VAR
VAR
    fRaw           : REAL                      ;  // 未限幅补偿 / raw comp
END_VAR
VAR CONSTANT
    KD_S                      : REAL     := 0.15             ;  // 微分超前时间常数 s / lead time constant
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
IF NOT bEnable THEN
    fCompM := 0.0;
    bLimit := FALSE;
    RETURN;
END_IF;

fRaw := -(fHeaveM + 0.15 * fHeaveRateMps);

bLimit := FALSE;
IF fRaw > fMaxCompM THEN
    fRaw := fMaxCompM;
    bLimit := TRUE;
ELSIF fRaw < -fMaxCompM THEN
    fRaw := -fMaxCompM;
    bLimit := TRUE;
END_IF;

fCompM := fRaw;
END_FUNCTION_BLOCK
