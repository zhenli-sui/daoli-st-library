(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringVoltageWindow
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·组串电压窗口
 * 功能 (Function)       :
 *   组串电压窗口校核：低温开路电压不得超逆变器最大输入电压，高温工作电压不得
 *   跌到 MPPT 下限以下。
 *     Voc(Tmin) = N × Voc_stc × [1 + βVoc/100 × (Tmin − 25)]
 *     Vmp(Tmax) = N × Vmp_stc × [1 + βVmp/100 × (Tmax − 25)]
 *   为什么两端都要校：只校低温 Voc 会漏掉高温 Vmp 跌破 MPPT 下限，表现为“夏天正午
 *   频繁退出 MPPT、功率跳变”；只校高温会漏掉冬天清晨的过压击穿（逆变器直接报 OV）。
 *   温度取极端值而不是月均值，且 Tmin 用极端最低气温、Tmax 用组件工作温度上限。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只校核，不修改组串配置；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nSer          : INT                      ｜ 每串组件数（1..40）
// [IN  ] fVocStc       : REAL                     ｜ 单块 Voc V（20..60）
// [IN  ] fVmpStc       : REAL                     ｜ 单块 Vmp V（15..50）
// [IN  ] fBetaVocPct   : REAL                     ｜ Voc 温度系数 %/℃（典型 −0.29）
// [IN  ] fBetaVmpPct   : REAL                     ｜ Vmp 温度系数 %/℃（典型 −0.35）
// [IN  ] fTminC        : REAL                     ｜ 极端最低电池温度 ℃（−40..0）
// [IN  ] fTmaxC        : REAL                     ｜ 极端最高电池温度 ℃（40..90）
// [IN  ] fInvMaxV      : REAL                     ｜ 逆变器最大直流输入 V（500..1500）
// [IN  ] fMpptMinV     : REAL                     ｜ MPPT 最低工作电压 V（100..800）
// [OUT ] fVocCold      : REAL                     ｜ 低温组串开路电压 V
// [OUT ] fVmpHot       : REAL                     ｜ 高温组串工作电压 V
// [OUT ] bVocOk        : BOOL                     ｜ 低温 Voc 未超上限
// [OUT ] bVmpOk        : BOOL                     ｜ 高温 Vmp 未跌破下限
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Voc(T)=N·Voc_stc·(1+βVoc/100·(T−25))；Vmp(T)=N·Vmp_stc·(1+βVmp/100·(T−25))
// 调用示例 / usage:
//   bOk := FC_DL_PvStringVoltageWindow(nSer := 20, fVocStc := 41.0, fVmpStc := 34.0,
//            fBetaVocPct := -0.29, fBetaVmpPct := -0.35, fTminC := -10.0, fTmaxC := 70.0,
//            fInvMaxV := 1100.0, fMpptMinV := 200.0, fVocCold => fVc, fVmpHot => fVh,
//            bVocOk => b1, bVmpOk => b2, bOk => bV);
//   // Voc(−10) = 20×41×(1+0.0029×35) = 903 V < 1100；Vmp(70) = 20×34×(1−0.0035×45)=573 V
// 扫描周期 / scan:  设计与改造阶段离线校核；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringVoltageWindow : BOOL
VAR_INPUT
    nSer           : INT;
    fVocStc        : REAL;
    fVmpStc        : REAL;
    fBetaVocPct    : REAL;
    fBetaVmpPct    : REAL;
    fTminC         : REAL;
    fTmaxC         : REAL;
    fInvMaxV       : REAL;
    fMpptMinV      : REAL;
END_VAR
VAR_OUTPUT
    fVocCold       : REAL;
    fVmpHot        : REAL;
    bVocOk         : BOOL;
    bVmpOk         : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
END_VAR
bOk := FALSE; fVocCold := 0.0; fVmpHot := 0.0; bVocOk := FALSE; bVmpOk := FALSE;
IF (nSer < 1) OR (nSer > 40) THEN
    FC_DL_PvStringVoltageWindow := FALSE;
    RETURN;
END_IF;
IF (fVocStc <= 0.0) OR (fVmpStc <= 0.0) OR (fInvMaxV <= 0.0) OR (fMpptMinV <= 0.0) THEN
    FC_DL_PvStringVoltageWindow := FALSE;
    RETURN;
END_IF;
IF (fTminC < -40.0) OR (fTminC > 0.0) OR (fTmaxC < 40.0) OR (fTmaxC > 90.0) THEN
    FC_DL_PvStringVoltageWindow := FALSE;
    RETURN;
END_IF;

fN := INT_TO_REAL(nSer);

// 段 1｜低温开路：负温度系数使电压升高
fVocCold := fN * fVocStc * (1.0 + (fBetaVocPct / 100.0) * (fTminC - 25.0));
bVocOk := fVocCold <= fInvMaxV;

// 段 2｜高温工作点：电压跌落，必须仍在 MPPT 窗口内
fVmpHot := fN * fVmpStc * (1.0 + (fBetaVmpPct / 100.0) * (fTmaxC - 25.0));
bVmpOk := fVmpHot >= fMpptMinV;

bOk := TRUE;
FC_DL_PvStringVoltageWindow := bOk;
END_FUNCTION
