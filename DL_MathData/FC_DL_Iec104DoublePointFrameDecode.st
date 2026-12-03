(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104DoublePointFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 双点遥信（DPI）解码与中间态处理。DPI 两位编码：00=中间态、
 *                         01=分、10=合、11=不确定。中间态是开关动作过程中的瞬态，
 *                         若直接当成"分"或"合"上报，会在每次倒闸时产生两个假变位。
 *                         正确做法是保持上一有效状态并标记 bHold，等稳定后再报变位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-101 第 7.2.1.2 节
 *                         双点信息定义（00 中间、01 分、10 合、11 不确定）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数比较。
 * 接口约定 (Contract)   : nDpi 0~3；nLastState 1 分/2 合/0 未知；输出稳定状态。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nDpi       : INT  ｜ 双点值 0~3
// [IN   ] nLastState : INT  ｜ 上一稳定状态 0 未知 1 分 2 合
// [OUT  ] nState     : INT  ｜ 本次输出状态 0 未知 1 分 2 合
// [OUT  ] bHold      : BOOL ｜ 中间态/不确定，保持上值
// [OUT  ] bChanged   : BOOL ｜ 相对上值发生有效变位
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 输出状态   : INT
// 计算口径 / formula: 0/3 → 保持；1 → 分；2 → 合；变位仅在稳定态之间比较
// 调用示例 / usage:
//   nS := FC_DL_Iec104DoublePointFrameDecode(nDpi := 2, nLastState := 1, nState => nS,
//   bHold => bH, bChanged => bC, bBad => bB);
// 扫描周期 / scan:  事件触发（每个双点信息解析时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；无状态，上一状态由调用方保存
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104DoublePointFrameDecode : INT
VAR_INPUT
    nDpi       : INT;   // 双点值 / Double point value
    nLastState : INT;   // 上一状态 / Previous state
END_VAR
VAR_OUTPUT
    nState   : INT;    // 输出状态 / Output state
    bHold    : BOOL;   // 保持上值 / Hold previous
    bChanged : BOOL;   // 有效变位 / Valid change
    bBad     : BOOL;   // 入参非法 / Bad input
END_VAR

FC_DL_Iec104DoublePointFrameDecode := 0;
nState := 0;
bHold := FALSE;
bChanged := FALSE;
bBad := FALSE;

IF (nDpi < 0) OR (nDpi > 3) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nLastState < 0) OR (nLastState > 2) THEN
    bBad := TRUE;
    RETURN;
END_IF;

CASE nDpi OF
1:
    nState := 1;        // 分
2:
    nState := 2;        // 合
0:
    // 中间态：开关动作过程，不产生变位
    bHold := TRUE;
    nState := nLastState;
3:
    // 不确定：采集异常，保持上值并提示
    bHold := TRUE;
    nState := nLastState;
ELSE
    bBad := TRUE;
    nState := nLastState;
END_CASE;

// 只有稳定态之间才比较变位；上值未知时第一次给出状态不算变位
IF (NOT bHold) AND (nLastState > 0) AND (nState <> nLastState) THEN
    bChanged := TRUE;
END_IF;

FC_DL_Iec104DoublePointFrameDecode := nState;
END_FUNCTION
