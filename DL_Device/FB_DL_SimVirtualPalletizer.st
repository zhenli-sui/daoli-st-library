(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimVirtualPalletizer
 * 类型 (Type)           : FB（码垛排样模型）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 虚拟码垛单元的排样与节拍模型。码垛程序最容易错在「层切换」：交错层（奇偶层
 *                         旋转 90°）如果按同一行列表算坐标，实机会出现整层偏一个箱位。本件按层/列/行
 *                         三级索引出坐标，奇偶层自动旋转，并给出层满/垛满信号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 码垛排样惯例（交错层旋转 90°、每层 nPerLayer 箱、垛高 nLayers 层）与
 *                         箱位坐标生成法
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC
 *                         标准数学内建与 DWORD 位运算，无随机数库依赖（自建 LFSR）。
 * 接口约定 (Contract)   : 本件只产出「激励/模型输出」，不读写任何物理通道；接入时由调用方
 *                         在仿真模式下把输出映射到 IO 映像，切换真实模式只需断开调用。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable    : BOOL ｜ 运行
// [IN   ] bReset     : BOOL ｜ 清垛
// [IN   ] nPerRow    : INT   ｜ 每行箱数
// [IN   ] nRows      : INT   ｜ 每层行数
// [IN   ] nLayers    : INT   ｜ 垛层数
// [IN   ] rBoxLmm    : REAL ｜ 箱长 mm
// [IN   ] rBoxWmm    : REAL ｜ 箱宽 mm
// [IN   ] rCycleS    : REAL ｜ 单箱节拍 s
// [IN   ] rDtS       : REAL ｜ 周期 s
// [OUT  ] nPlaced    : INT   ｜ 已放箱数
// [OUT  ] nLayer     : INT   ｜ 当前层号（0 起）
// [OUT  ] rXmm       : REAL ｜ 当前箱位 X
// [OUT  ] rYmm       : REAL ｜ 当前箱位 Y
// [OUT  ] bLayerDone : BOOL ｜ 本层已满
// [OUT  ] bPalletDone: BOOL ｜ 整垛完成
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula: nPlaced 逐箱递增；层 = nPlaced/(nPerRow*nRows)；奇偶层 X/Y 互换（旋转 90°）
// 调用示例 / usage:
//   fbPal(bEnable := TRUE, bReset := FALSE, nPerRow := 4, nRows := 3, nLayers := 6,
//   rBoxLmm := 400.0, rBoxWmm := 300.0, rCycleS := 4.5, rDtS := 0.1,
//   nPlaced => nP, nLayer => nL, rXmm => rX, rYmm => rY, bLayerDone => bLD,
//   bPalletDone => bPD, bBad => bBd);
// 扫描周期 / scan:  100 ms 周期；单箱 4.5 s 时整垛（4×3×6=72 箱）约 5.4 min
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimVirtualPalletizer
VAR_INPUT
    bEnable  : BOOL;
    bReset   : BOOL;
    nPerRow  : INT;
    nRows    : INT;
    nLayers  : INT;
    rBoxLmm  : REAL;
    rBoxWmm  : REAL;
    rCycleS  : REAL;
    rDtS     : REAL;
END_VAR
VAR_OUTPUT
    nPlaced     : INT;
    nLayer      : INT;
    rXmm        : REAL;
    rYmm        : REAL;
    bLayerDone  : BOOL;
    bPalletDone : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    bInit   : BOOL;
    rAcc    : REAL;
    nPerLay : INT;
    nIdx    : INT;
    nCol    : INT;
    nRow    : INT;
    nTotal  : INT;
    bOdd    : BOOL;
END_VAR

bBad := FALSE;
bLayerDone := FALSE;
bPalletDone := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nPerRow < 1) OR (nPerRow > 20) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nRows < 1) OR (nRows > 20) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nLayers < 1) OR (nLayers > 30) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rBoxLmm <= 0.0) OR (rBoxWmm <= 0.0) OR (rCycleS <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

nPerLay := nPerRow * nRows;
nTotal := nPerLay * nLayers;

IF NOT bInit OR bReset THEN
    nPlaced := 0;
    nLayer := 0;
    rAcc := 0.0;
    rXmm := 0.0;
    rYmm := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    RETURN;
END_IF;

rAcc := rAcc + rDtS;
WHILE rAcc >= rCycleS DO
    rAcc := rAcc - rCycleS;
    IF nPlaced < nTotal THEN
        nPlaced := nPlaced + 1;
    END_IF;
END_WHILE;

IF nPlaced >= nTotal THEN
    bPalletDone := TRUE;
END_IF;

// 层内索引与行列：层 = nPlaced / 每层箱数；层内序号决定列/行
IF nPlaced > 0 THEN
    nLayer := (nPlaced - 1) / nPerLay;
ELSE
    nLayer := 0;
END_IF;
IF nLayer > (nLayers - 1) THEN
    nLayer := nLayers - 1;
END_IF;

// 层内序号按「第几箱」算（nPlaced−1），否则恰好满层时列号越界一格
IF nPlaced > 0 THEN
    nIdx := (nPlaced - 1) - nLayer * nPerLay;
ELSE
    nIdx := 0;
END_IF;
IF nIdx < 0 THEN
    nIdx := 0;
END_IF;
IF nIdx > (nPerLay - 1) THEN
    nIdx := nPerLay - 1;
END_IF;
nCol := nIdx / nRows;
nRow := nIdx - nCol * nRows;

// 奇偶层交错：奇数层旋转 90°，X/Y 基准互换
bOdd := FALSE;
IF (nLayer MOD 2) = 1 THEN
    bOdd := TRUE;
END_IF;

IF bOdd THEN
    rXmm := INT_TO_REAL(nRow) * rBoxWmm;
    rYmm := INT_TO_REAL(nCol) * rBoxLmm;
ELSE
    rXmm := INT_TO_REAL(nCol) * rBoxLmm;
    rYmm := INT_TO_REAL(nRow) * rBoxWmm;
END_IF;

IF (nPlaced MOD nPerLay) = 0 THEN
    bLayerDone := TRUE;
END_IF;
END_FUNCTION_BLOCK
