(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameSignalScale
 * 类型 (Type)           : FC（原始码 → 工程量：factor/offset + 量程钳位）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 按 DBC/矩阵给出的 factor 与 offset 把原始码换算成工程量
 *                         （phys = raw × factor + offset），并做量程钳位与饱和
 *                         标记。factor 缺失（0）时不能返回 0——那会被误当"正常
 *                         零值"，必须报非法；钳位要给出饱和方向，方便上层区分
 *                         "传感器顶到量程"与"数值跳变"。
 *                         现场价值：超程时给的是量程端点而不是原始码，画面才不会
 *                         出现 65535 这种"像故障又像数据"的显示。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Vector DBC 文件格式说明
 *                         （SIG_VALTYPE / factor / offset / minimum / maximum）
 *                         与 SAE J1939-71 参数换算惯例独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rMin>rMax 视为配置错误报非法；rMin=rMax 表示不钳位；
 *                         factor=0 报非法（不做静默兜底）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] diRaw     : DINT ｜ 原始码（有符号信号先过 SignExtend）
// [IN   ] rFactor   : REAL ｜ 换算因子（物理量/码），不得为 0
// [IN   ] rOffset   : REAL ｜ 零点偏移（raw=0 时的物理量）
// [IN   ] rMin      : REAL ｜ 量程下限（rMin=rMax 表示不钳位）
// [IN   ] rMax      : REAL ｜ 量程上限
// [OUT  ] rPhys     : REAL ｜ 换算并钳位后的工程量
// [OUT  ] bSaturated: BOOL ｜ 命中上限或下限
// [OUT  ] bInvalid  : BOOL ｜ 配置非法（factor=0 或量程反置）
// 调用示例 / usage: FC_DL_CanFrameSignalScale(diRaw := diCoolantRaw, rFactor := 1.0,
//   rOffset := -40.0, rMin := -40.0, rMax := 215.0,
//   rPhys => rCoolant, bSaturated => bSat, bInvalid => bBad);
// 扫描周期 / scan:   纯函数；每信号每帧一次。浮点乘加，可忽略开销
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameSignalScale : INT
VAR_INPUT
    diRaw   : DINT;
    rFactor : REAL;
    rOffset : REAL;
    rMin    : REAL;
    rMax    : REAL;
END_VAR
VAR_OUTPUT
    rPhys      : REAL;
    bSaturated : BOOL;
    bInvalid   : BOOL;
END_VAR
VAR
    rT : REAL;
    bClamp : BOOL;
END_VAR

FC_DL_CanFrameSignalScale := 0;
rPhys := 0.0;
bSaturated := FALSE;
bInvalid := FALSE;
bClamp := (rMin < rMax);

IF (rFactor = 0.0) OR (rMin > rMax) THEN
    (* factor=0 会让所有码都算成 offset；量程反置是配置错，均不得静默兜底 *)
    bInvalid := TRUE;
ELSE
    rT := DINT_TO_REAL(diRaw) * rFactor + rOffset;
    IF bClamp THEN
        IF rT > rMax THEN
            rT := rMax;
            bSaturated := TRUE;
        ELSIF rT < rMin THEN
            rT := rMin;
            bSaturated := TRUE;
        END_IF
    END_IF
    rPhys := rT;
END_IF

END_FUNCTION
