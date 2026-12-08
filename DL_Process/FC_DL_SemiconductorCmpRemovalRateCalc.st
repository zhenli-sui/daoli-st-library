(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiconductorCmpRemovalRateCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·CMP 抛光
 * 功能 (Function)       :
 *   CMP 材料去除率（Preston 方程）。
 *     RR = Kp · P · V
 *   Kp 为 Preston 系数（nm/min 每 psi·m/s），随浆料/膜种标定；
 *   P 为下压力 psi，V 为相对线速度 m/s。
 *   为什么不能用经验固定速率：同一台机换浆料后 Kp 变化 2~3 倍，
 *   按固定速率定时会长出 50 nm 过磨或 30 nm 欠磨，直接废片。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SEMI S2/S8 安全准则、SEMI M1 硅片尺寸、Deal-Grove 氧化动力学、Preston 抛光方程、GB/T 12962 硅单晶
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : Kp 由当班 blanket 片标定；输出含预计去除厚度
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPressurePsi   : REAL                     ｜ 下压力 psi（0.5..10）
// [IN  ] fVelMps        : REAL                     ｜ 相对线速度 m/s（0.1..3）
// [IN  ] fPrestonK      : REAL                     ｜ Preston 系数 nm/min/(psi·m/s)（1..1000）
// [IN  ] fTimeMin       : REAL                     ｜ 抛光时间 min（0.1..30）
// [OUT ] fRateNmMin     : REAL                     ｜ 去除率 nm/min
// [OUT ] fRemovedNm     : REAL                     ｜ 预计去除 nm
// [OUT ] bOk            : BOOL                     ｜ 参数合法
// [LOC ] fP             : REAL                     ｜ 限幅压力
// 计算口径 / formula:
//   RR = Kp·P·V（nm/min）；removed = RR·t
// 调用示例 / usage:
//   r := FC_DL_SemiconductorCmpRemovalRateCalc(fPressurePsi := 3.5, fVelMps := 1.2, fPrestonK := 120.0,
//                fTimeMin := 1.5, fRateNmMin => 504.0, fRemovedNm => 756.0,
//                bOk => TRUE);
//   // 3.5 psi、1.2 m/s、Kp=120、1.5 min → 504 nm/min，去 756 nm → fRateNmMin=504.0；fRemovedNm=756.0；bOk=TRUE
// 扫描周期 / scan:  事件触发（每批开跑前算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiconductorCmpRemovalRateCalc : BOOL
VAR_INPUT
    fPressurePsi   : REAL                      ;  // 下压力 psi（0.5..10） / down pressure
    fVelMps        : REAL                      ;  // 相对线速度 m/s（0.1..3） / relative velocity
    fPrestonK      : REAL                      ;  // Preston 系数 nm/min/(psi·m/s)（1..1000） / Preston coefficient
    fTimeMin       : REAL                      ;  // 抛光时间 min（0.1..30） / polish time
END_VAR
VAR_OUTPUT
    fRateNmMin     : REAL                      ;  // 去除率 nm/min / removal rate
    fRemovedNm     : REAL                      ;  // 预计去除 nm / removed thickness
    bOk            : BOOL                      ;  // 参数合法 / valid
END_VAR
VAR
    fP             : REAL                      ;  // 限幅压力 / clamped pressure
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
bOk := (fPrestonK > 0.0) AND (fVelMps > 0.0) AND (fTimeMin >= 0.0);
IF NOT bOk THEN
    fRateNmMin := 0.0;
    fRemovedNm := 0.0;
    FC_DL_SemiconductorCmpRemovalRateCalc := FALSE;
    RETURN;
END_IF;

fP := fPressurePsi;
IF fP < 0.0 THEN fP := 0.0; END_IF;

fRateNmMin := fPrestonK * fP * fVelMps;
fRemovedNm := fRateNmMin * fTimeMin;

FC_DL_SemiconductorCmpRemovalRateCalc := TRUE;
END_FUNCTION
