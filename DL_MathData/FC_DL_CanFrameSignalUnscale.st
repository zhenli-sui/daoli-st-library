(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameSignalUnscale
 * 类型 (Type)           : FC（工程量 → 原始码：反算 + 四舍五入 + 越界拒写）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 发送侧的逆换算：由工程量反算原始码。三件事必须做对——
 *                         ① 四舍五入按"最近"而不是截断（截断系统性偏小半码）；
 *                         ② 负数四舍五入方向要对称（-0.5 → -1，不能恒取 -0）；
 *                         ③ 算出的码若超出位宽或物理量程，必须拒写并报越界，
 *                         绝不能截到端点悄悄发出去（对方会当真值用）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Vector DBC 换算定义与
 *                         SAE J1939-71 参数范围约定独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 位宽限 1~31；bOutOfRange=TRUE 时 diRaw 输出 0 且
 *                         调用方必须放弃发送该帧，不得把 0 当成有效值。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPhys    : REAL ｜ 待发送的工程量
// [IN   ] rFactor  : REAL ｜ 换算因子（物理量/码），不得为 0
// [IN   ] rOffset  : REAL ｜ 零点偏移
// [IN   ] nLen     : INT  ｜ 目标位宽 1~31（有符号信号也按无符号码域判界）
// [OUT  ] diRaw    : DINT ｜ 反算出的原始码（越界时为 0）
// [OUT  ] bOutOfRange : BOOL ｜ 超码域或配置非法
// 调用示例 / usage: FC_DL_CanFrameSignalUnscale(rPhys := rTargetTemp, rFactor := 1.0,
//   rOffset := -40.0, nLen := 8, diRaw => diCode, bOutOfRange => bBad);
//   IF NOT bBad THEN FC_DL_CanFrameBitFieldSet(...) END_IF
// 扫描周期 / scan:   纯函数；每信号每次组帧一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameSignalUnscale : INT
VAR_INPUT
    rPhys   : REAL;
    rFactor : REAL;
    rOffset : REAL;
    nLen    : INT;
END_VAR
VAR_OUTPUT
    diRaw       : DINT;
    bOutOfRange : BOOL;
END_VAR
VAR
    rT     : REAL;
    rMax   : REAL;
    rRnd   : REAL;
    dwOne  : DWORD := 16#00000001;
    dwTop  : DWORD;
    diTop  : DINT;
END_VAR

FC_DL_CanFrameSignalUnscale := 0;
diRaw := 0;
bOutOfRange := FALSE;

IF (rFactor = 0.0) OR (nLen < 1) OR (nLen > 31) THEN
    bOutOfRange := TRUE;
ELSE
    rT := (rPhys - rOffset) / rFactor;
    (* 最近取整：正数 +0.5 截断，负数 -0.5 截断（对称） *)
    IF rT >= 0.0 THEN
        rRnd := rT + 0.5;
        diRaw := REAL_TO_INT(TRUNC(rRnd));
    ELSE
        rRnd := rT - 0.5;
        diRaw := REAL_TO_INT(TRUNC(rRnd));
    END_IF

    dwTop := SHL(dwOne, nLen) - dwOne;
    diTop := DWORD_TO_DINT(dwTop);
    IF (diRaw > diTop) OR (diRaw < 0) THEN
        bOutOfRange := TRUE;
        diRaw := 0;
    END_IF
END_IF

END_FUNCTION
