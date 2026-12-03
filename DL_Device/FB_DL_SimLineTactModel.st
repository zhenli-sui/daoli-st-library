(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLineTactModel
 * 类型 (Type)           : FB（有内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（产线节拍模型）
 * 功能 (Function)       : 虚拟产线节拍测量与产能折算。按工位出件边沿累计件数，用
 *                         「窗口时长 / 窗口件数」求实测节拍（不用单件瞬时值，瞬时值被
 *                         扫码抖动与缓存污染），窗口满才刷新，再折算 pcs/h 与相对目标
 *                         偏差。时间基准由调用方以 tNow 给入，块内不自造时钟。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生产系统建模与仿真》节拍-产能
 *                         关系与 VDI 3633 仿真模型验证口径；实现独立。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TIME_TO_REAL 为标准转换。
 * 接口约定 (Contract)   : 出件为上升沿；tNow 为单调递增的运行时钟；节拍以秒计。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bPartOut    : BOOL ｜ 工位出件信号（上升沿计一件）
// [IN   ] bEnable     : BOOL ｜ 使能（停线时冻结统计）
// [IN   ] tNow        : TIME ｜ 运行时钟（调用方提供，单调递增）
// [IN   ] rTargetCtS  : REAL ｜ 目标节拍 s
// [IN   ] nWinParts   : INT  ｜ 平滑窗口件数（建议 5~20）
// [IN   ] bReset      : BOOL ｜ 复位统计
// [OUT  ] rCtS        : REAL ｜ 实测节拍 s
// [OUT  ] rPcsH       : REAL ｜ 折算产能 pcs/h
// [OUT  ] rDevPct     : REAL ｜ 相对目标偏差 %
// [OUT  ] nCount      : INT  ｜ 累计件数
// [OUT  ] bValid      : BOOL ｜ 节拍有效（窗口已满）
// 扫描周期 / scan:  20 ms 周期（出件脉宽须大于一个周期，否则漏计）
// 运行环境 / env:   IEC 61131-3 标准 ST；tNow 必须由调用方给出，块内不读系统时钟
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLineTactModel
VAR_INPUT
    bPartOut   : BOOL;   // 出件 / Part out
    bEnable    : BOOL;   // 使能 / Enable
    tNow       : TIME;   // 运行时钟 / Run clock
    rTargetCtS : REAL;   // 目标节拍 [s] / Target cycle time [s]
    nWinParts  : INT;    // 窗口件数 [-]/ Window parts [-]
    bReset     : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    rCtS       : REAL;   // 节拍 [s] / Cycle time [s]
    rPcsH      : REAL;   // 产能 [pcs/h] / Throughput [pcs/h]
    rDevPct    : REAL;   // 偏差 [%] / Deviation [%]
    nCount     : INT;    // 累计件数 [-]/ Part count [-]
    bValid     : BOOL;   // 有效 / Valid
END_VAR
VAR
    bOld       : BOOL;   // 上一周期出件 / Previous part out
    tWinStart  : TIME;   // 窗口起点 / Window start
    nWinCnt    : INT;    // 窗口内件数 / Parts in window
    bWinOpen   : BOOL;   // 窗口已开 / Window opened
    rSpanS     : REAL;   // 窗口时长 [s] / Window span [s]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜复位
IF bReset THEN
    nCount := 0;
    nWinCnt := 0;
    rCtS := 0.0;
    rPcsH := 0.0;
    rDevPct := 0.0;
    bValid := FALSE;
    bWinOpen := FALSE;
    bOld := bPartOut;
    RETURN;
END_IF;

// 段 2｜出件沿计数（停线冻结）
IF bEnable AND bPartOut AND NOT bOld THEN
    nCount := nCount + 1;
    nWinCnt := nWinCnt + 1;
    IF NOT bWinOpen THEN
        tWinStart := tNow;   // 窗口首件开窗，时长从首件计
        bWinOpen := TRUE;
    END_IF;
END_IF;
bOld := bPartOut;

// 段 3｜窗口结算：件数达标才刷新节拍，窗口立即重开
IF bWinOpen AND nWinParts > 0 AND nWinCnt >= nWinParts THEN
    rSpanS := TIME_TO_REAL(tNow - tWinStart) / 1000.0;
    IF rSpanS > DL_EPS THEN
        rCtS := rSpanS / INT_TO_REAL(nWinCnt - 1);   // n 件之间只有 n−1 个间隔
        bValid := TRUE;
    END_IF;
    nWinCnt := 0;
    bWinOpen := FALSE;
END_IF;

// 段 4｜产能与偏差（仅在节拍有效时更新，避免用零节拍去除）
IF bValid AND rCtS > DL_EPS THEN
    rPcsH := 3600.0 / rCtS;
    IF rTargetCtS > DL_EPS THEN
        rDevPct := ((rCtS - rTargetCtS) / rTargetCtS) * 100.0;
    ELSE
        rDevPct := 0.0;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
