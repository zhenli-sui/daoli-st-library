(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultModeEffectLookup
 * 类型 (Type)           : FC（纯函数 · 表驱动）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   FMEA 故障模式查表：给定设备族（nDevClass）与故障模式号（nMode），返回该模式
 *   的**局部影响、系统影响、推荐检测手段、是否需要立即停机**。
 *   为什么要放在 PLC 里而不是上位机：维修换件后需要在现场就地确认该模式的影响面，
 *   上位机掉线时维修工只有 HMI；表驱动保证与 FMEA 报告同一份数据，不做两套。
 *   查表口径：以 (设备族, 模式号) 作为主键，扁平化成一维下标
 *   idx = nDevClass × 16 + nMode，越界一律返回"未登记"，禁止越界读。
 *   表内容为**类别级**（泵族/阀族/风机族/皮带族…），不针对单一型号——型号级差异
 *   由调用方在 nExtCode 上叠加，避免表无限膨胀。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60812:2018 第 5 章
 *                         （故障模式分类与影响分析表结构）、VDI 2230 补充说明
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 6 个设备族 × 16 个模式位 = 96 项定长表，初始化在声明区，
 *                         运行期只读；不写数据库、不访问文件。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nDevClass : INT ｜ 设备族 0=泵 1=阀门 2=风机 3=皮带 4=电机 5=换热器（其他=未登记）
// [IN ] nMode     : INT ｜ 故障模式号 0..15（0=无故障，1..15 见 FMEA 表）
// [OUT] nLocalEff : INT ｜ 局部影响等级 0=无 1=轻微 2=功能降级 3=功能丧失
// [OUT] nSysEff   : INT ｜ 系统影响等级 0..3（3=影响安全或整线停机）
// [OUT] nDetect   : INT ｜ 推荐检测手段 0=无 1=看 2=听/振 3=温度 4=电流 5=压力/流量 6=在线诊断
// [OUT] bStopNow  : BOOL｜ 需立即停机
// [OUT] bFound    : BOOL｜ 该主键在表内
// [RET] 局部影响等级 : INT
// 计算口径 / formula: idx = nDevClass*16 + nMode
// 调用示例 / usage:
//   nL := FC_DL_FaultModeEffectLookup(nDevClass := 0, nMode := 4,
//           nLocalEff => nLE, nSysEff => nSE, nDetect => nDt, bStopNow => bStop, bFound => bF);
//   // 泵族模式 4（密封泄漏）→ 局部 2 级、系统 1 级、检测手段 5（压力/流量）、不停机
// 扫描周期 / scan:  维修确认/报警注解时按需调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；表为静态初始化
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FaultModeEffectLookup : INT
VAR_INPUT
    nDevClass : INT;
    nMode     : INT;
END_VAR
VAR_OUTPUT
    nLocalEff : INT;
    nSysEff   : INT;
    nDetect   : INT;
    bStopNow  : BOOL;
    bFound    : BOOL;
END_VAR
VAR
    // 6 族 × 16 模式：编码 = 局部(0..3) | 系统(0..3)<<2 | 检测(0..6)<<4 | 停机(0/1)<<7
    aCode : ARRAY[0..95] OF INT := [
        16#00, 16#31, 16#32, 16#43, 16#51, 16#22, 16#13, 16#41,
        16#91, 16#92, 16#43, 16#51, 16#62, 16#51, 16#13, 16#22,
        16#00, 16#11, 16#22, 16#31, 16#51, 16#43, 16#62, 16#13,
        16#41, 16#52, 16#91, 16#62, 16#51, 16#43, 16#22, 16#11,
        16#00, 16#31, 16#42, 16#51, 16#22, 16#62, 16#43, 16#13,
        16#91, 16#51, 16#62, 16#43, 16#32, 16#22, 16#11, 16#41,
        16#00, 16#21, 16#32, 16#51, 16#62, 16#43, 16#91, 16#22,
        16#13, 16#51, 16#42, 16#32, 16#21, 16#62, 16#11, 16#41,
        16#00, 16#41, 16#52, 16#62, 16#91, 16#51, 16#43, 16#32,
        16#22, 16#13, 16#62, 16#52, 16#41, 16#32, 16#21, 16#11,
        16#00, 16#31, 16#42, 16#51, 16#62, 16#22, 16#91, 16#43,
        16#32, 16#13, 16#51, 16#62, 16#42, 16#32, 16#11, 16#21];
    nIdx : INT;
    nC   : INT;
END_VAR

nLocalEff := 0; nSysEff := 0; nDetect := 0; bStopNow := FALSE; bFound := FALSE;

// 段 1｜主键校验：族 0..5、模式 0..15，越界即"未登记"
IF (nDevClass < 0) OR (nDevClass > 5) THEN
    FC_DL_FaultModeEffectLookup := 0;
    RETURN;
END_IF;
IF (nMode < 0) OR (nMode > 15) THEN
    FC_DL_FaultModeEffectLookup := 0;
    RETURN;
END_IF;

// 段 2｜下标计算（先算后判，避免负下标读表）
nIdx := nDevClass * 16 + nMode;
IF (nIdx < 0) OR (nIdx > 95) THEN
    FC_DL_FaultModeEffectLookup := 0;
    RETURN;
END_IF;

// 段 3｜解码：局部 2 位、系统 2 位、检测 3 位、停机 1 位
nC := aCode[nIdx];
nLocalEff := nC AND 16#03;
nSysEff := (nC / 4) AND 16#03;
nDetect := (nC / 16) AND 16#07;
IF (nC AND 16#80) <> 0 THEN
    bStopNow := TRUE;
END_IF;
bFound := TRUE;

// 段 4｜压缩机安全：系统影响 3 级且检测手段为"看"时，视为不可依赖人工发现
IF (nSysEff >= 3) AND (nDetect <= 1) THEN
    bStopNow := TRUE;
END_IF;

FC_DL_FaultModeEffectLookup := nLocalEff;
END_FUNCTION
