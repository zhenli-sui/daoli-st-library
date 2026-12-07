(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSensorStuckAt
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·传感器故障注入
 * 功能 (Function)       :
 *   注入"传感器卡值"（stuck-at）故障：输出冻结在最后一个有效值，持续 N 个周期后
 *   按限速恢复正常跟踪，模拟"仪表接线松动后又被振回"的现实过程。
 *   为什么不能直接"冻结到底"：真实现场卡值有两种结局——永久卡死（需检修）
 *   与瞬时卡值（接触不良自恢复）。只仿真前者，会让"卡值检测算法"在恢复沿上
 *   误报"阶跃变化/变化率超限"，掩盖真正的检测能力。本件提供恢复沿，使
 *   卡值检测、变化率报警、滤波器复位逻辑都能被完整验证。
 *   恢复用限速而非直接跳变：真实变送器恢复瞬间的输出受内部滤波影响，
 *   是斜率有限的过渡，直接跳变会制造一个现实中不存在的阶跃。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-2 表 A.6
 *                         （传感器诊断覆盖）与 NAMUR NE 43 故障值语义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；bInject 由测试脚本或外部逻辑驱动
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] fIn        : REAL ｜ 真实测量值
// [IN ] bInject    : BOOL｜ TRUE 进入卡值状态（上升沿锁存当前值）
// [IN ] nHoldMs    : REAL ｜ 卡值持续时长 ms（0=一直卡到 bInject 撤销）
// [IN ] fRecoverRate : REAL ｜ 恢复限速（工程量/秒，0 表示不限速）
// [IN ] fDtMs      : REAL ｜ 调用间隔 ms
// [OUT] fOut       : REAL ｜ 输出
// [OUT] bStuck     : BOOL｜ 当前处于卡值状态
// [OUT] fHeldMs    : REAL ｜ 已卡值时长 ms
// [OUT] fLag       : REAL ｜ 输出与真实值之差（恢复期间非零）
// 计算口径 / formula: 卡值期 fOut 恒定；恢复期 |ΔfOut| ≤ fRecoverRate×dt
// 调用示例 / usage:
//   fbK(bEnable := TRUE, fIn := fFlow, bInject := bTestStuck, nHoldMs := 3000.0,
//       fRecoverRate := 20.0, fDtMs := 100.0, fOut => fF, bStuck => bS, fHeldMs => fH);
//   // 卡 3 s 后以 20 单位/s 追平，100 ms 周期每次最多挪 2 个单位
// 扫描周期 / scan:  与任务同周期；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimSensorStuckAt
VAR_INPUT
    bEnable      : BOOL;
    fIn          : REAL;
    bInject      : BOOL;
    nHoldMs      : REAL;
    fRecoverRate : REAL;
    fDtMs        : REAL;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    bStuck : BOOL;
    fHeldMs : REAL;
    fLag   : REAL;
END_VAR
VAR
    fHeld    : REAL;
    bActive  : BOOL;
    bPrevInj : BOOL;
    fMaxStep : REAL;
    fDelta   : REAL;
    bInit    : BOOL;
END_VAR

IF NOT bInit THEN
    fOut := fIn;
    fHeld := fIn;
    fHeldMs := 0.0;
    bActive := FALSE;
    bPrevInj := FALSE;
    bInit := TRUE;
END_IF;

// 段 1｜直通
IF NOT bEnable THEN
    fOut := fIn;
    bStuck := FALSE;
    fHeldMs := 0.0;
    fLag := 0.0;
    bActive := FALSE;
    bPrevInj := bInject;
    RETURN;
END_IF;

// 段 2｜注入上升沿：锁存当前真实值作为卡值
IF bInject AND NOT bPrevInj THEN
    bActive := TRUE;
    fHeld := fIn;
    fHeldMs := 0.0;
END_IF;

// 段 3｜卡值计时与会话结束：nHoldMs=0 时只由 bInject 撤销决定
IF bActive THEN
    fHeldMs := fHeldMs + fDtMs;
    IF NOT bInject THEN
        bActive := FALSE;
    ELSIF (nHoldMs > 0.0) AND (fHeldMs >= nHoldMs) THEN
        bActive := FALSE;              // 定时结束，进入恢复段
    END_IF;
END_IF;

// 段 4｜输出：卡值期恒定，恢复期限速追平
IF bActive THEN
    fOut := fHeld;
    bStuck := TRUE;
ELSE
    bStuck := FALSE;
    IF fRecoverRate > 0.0 THEN
        fMaxStep := fRecoverRate * (fDtMs / 1000.0);
        fDelta := fIn - fOut;
        IF fDelta > fMaxStep THEN
            fOut := fOut + fMaxStep;
        ELSIF fDelta < (0.0 - fMaxStep) THEN
            fOut := fOut - fMaxStep;
        ELSE
            fOut := fIn;
        END_IF;
    ELSE
        fOut := fIn;
    END_IF;
END_IF;

fLag := fOut - fIn;
bPrevInj := bInject;
END_FUNCTION_BLOCK
