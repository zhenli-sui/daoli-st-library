(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLineWipBuffer
 * 类型 (Type)           : FB（有内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（缓冲水位）
 * 功能 (Function)       : 虚拟产线缓冲段在制品水位仿真与溢缺判定。入件上升沿 +1、出件
 *                         上升沿 −1，水位限幅在 [0, 容量]；溢出与缺料各自保持 tHold 才
 *                         置位，避免单件瞬态（同周期进出、扫码漏读）触发假报警。同时
 *                         输出水位占容量比，供拉式补货与缓存设计核算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生产系统建模与仿真》缓冲容量与
 *                         Little 定律水位口径；去抖保持为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准块。
 * 接口约定 (Contract)   : 进出口均为上升沿事件；水位为件数。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bIn      : BOOL ｜ 入件信号（上升沿 +1）
// [IN   ] bOut     : BOOL ｜ 出件信号（上升沿 −1）
// [IN   ] nCap     : INT  ｜ 缓冲容量 件
// [IN   ] tHold    : TIME ｜ 溢缺保持时间
// [IN   ] bReset   : BOOL ｜ 复位（水位清零）
// [OUT  ] nWip     : INT  ｜ 当前水位 件
// [OUT  ] rFillPct : REAL ｜ 水位占容量 %
// [OUT  ] bOverflow: BOOL ｜ 溢出（保持确认）
// [OUT  ] bStarved : BOOL ｜ 缺料（保持确认）
// 扫描周期 / scan:  20 ms 周期（事件脉宽须大于一个周期）
// 运行环境 / env:   IEC 61131-3 标准 ST；水位为块内状态，掉电不保持（仿真件）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLineWipBuffer
VAR_INPUT
    bIn     : BOOL;   // 入件 / Part in
    bOut    : BOOL;   // 出件 / Part out
    nCap    : INT;    // 容量 [-] / Capacity [-]
    tHold   : TIME;   // 保持 [s] / Hold time [s]
    bReset  : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    nWip      : INT;    // 水位 [-] / Work in process [-]
    rFillPct  : REAL;   // 水位比 [%] / Fill level [%]
    bOverflow : BOOL;   // 溢出 / Overflow
    bStarved  : BOOL;   // 缺料 / Starved
END_VAR
VAR
    bInOld   : BOOL;
    bOutOld  : BOOL;
    nLevel   : INT;
    tonOver  : TON;
    tonStar  : TON;
    bFull    : BOOL;
    bEmpty   : BOOL;
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜复位
IF bReset THEN
    nLevel := 0;
    nWip := 0;
    rFillPct := 0.0;
    bOverflow := FALSE;
    bStarved := FALSE;
    bInOld := bIn;
    bOutOld := bOut;
    tonOver(IN := FALSE, PT := tHold);
    tonStar(IN := FALSE, PT := tHold);
    RETURN;
END_IF;

// 段 2｜事件计数：出件先算，同周期进出一进一出水位不变（顺序不影响净变化）
IF bOut AND NOT bOutOld THEN
    IF nLevel > 0 THEN
        nLevel := nLevel - 1;
    END_IF;
END_IF;
IF bIn AND NOT bInOld THEN
    IF nCap > 0 AND nLevel < nCap THEN
        nLevel := nLevel + 1;
    ELSIF nCap <= 0 THEN
        nLevel := nLevel + 1;   // 未设容量时只累计不拦截
    END_IF;
END_IF;
bInOld := bIn;
bOutOld := bOut;

// 段 3｜水位与占比
nWip := nLevel;
IF nCap > 0 THEN
    rFillPct := (INT_TO_REAL(nLevel) / INT_TO_REAL(nCap)) * 100.0;
ELSE
    rFillPct := 0.0;
END_IF;

// 段 4｜溢缺判据（满/空，保持 tHold 才认）
bFull := (nCap > 0) AND (nLevel >= nCap);
bEmpty := (nLevel <= 0);
tonOver(IN := bFull, PT := tHold);
tonStar(IN := bEmpty, PT := tHold);
bOverflow := tonOver.Q;
bStarved := tonStar.Q;

END_FUNCTION_BLOCK
