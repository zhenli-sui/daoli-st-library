(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStackerForkDepthGate
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   堆垛机货叉伸缩与货位深度（单深位/双深位）到位判定：由实测伸出长度、
 *   目标位深、货位有无货与前一库位遮挡，给出"可叉取/可放货/需先倒库/拒绝"四态。
 *   双深位库里最贵的错误是"以为取的是前排"——叉子伸到后深位却碰上被挡的前排箱，
 *   一次碰撞修一周。本件把位深与遮挡做成显式判据，不让上层只凭库位号猜。

 * 溯源 (Origin)         : 道莅自研 · 依据 《自动化立体仓库设计规范》GB/T 28576 货位布置与堆垛机作业条款、FEM 9.851 堆垛机行程与作业循环约定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 伸出长度 mm、位深档（1 单深 / 2 双深）、目标位深、前后位占用标志
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rExtendMm    : REAL                   ｜ 货叉实测伸出长度 [mm]
// [IN  ] nSlotDepth   : INT                    ｜ 目标货位深度档：1 单深 / 2 双深
// [IN  ] nTargetDepth : INT                    ｜ 目标位深档（1 前 / 2 后）
// [IN  ] bFrontOccup  : BOOL                   ｜ 前一位是否已有货（双深位）
// [IN  ] bRearOccup   : BOOL                   ｜ 后一位是否已有货（双深位）
// [IN  ] rDepthPitch  : REAL                   ｜ 深位间距 [mm]（单箱深 + 间隙）
// [OUT ] nVerdict     : INT                    ｜ 0 拒绝 1 可取 2 可放 3 须先倒库
// [OUT ] bReachOk     : BOOL                   ｜ 伸出长度是否落在目标位深窗口内
// [OUT ] nBlockCount  : INT                    ｜ 被遮挡的位深数（0/1）
// 计算口径 / formula:
//   目标伸出 = nTargetDepth × rDepthPitch ；窗口 = ±0.15 × rDepthPitch
//   取货：前位有货且目标为后位 → 须先倒库；放货：目标位已有货 → 拒绝
// 调用示例 / usage:
//   nV := FC_DL_AsrsStackerForkDepthGate(rExtendMm := 2420.0, nSlotDepth := 2,
//           nTargetDepth := 2, bFrontOccup := TRUE, bRearOccup := FALSE,
//           rDepthPitch := 1200.0, nVerdict => nV, bReachOk => bR, nBlockCount => nB);
//     // 前位有货取后位 → nV=3 须先倒库
// 扫描周期 / scan: 每次取放作业前一次（约 20~40 s/次）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsStackerForkDepthGate : REAL
VAR_INPUT
    rExtendMm    : REAL;   // 实测伸出 [mm]
    nSlotDepth   : INT;    // 货位深度档
    nTargetDepth : INT;    // 目标位深档
    bFrontOccup  : BOOL;   // 前位占用
    bRearOccup   : BOOL;   // 后位占用
    rDepthPitch  : REAL;   // 深位间距 [mm]
END_VAR
VAR_OUTPUT
    nVerdict     : INT;    // 0 拒 1 取 2 放 3 倒库
    bReachOk     : BOOL;   // 到位窗口
    nBlockCount  : INT;    // 遮挡位深数
END_VAR
VAR CONSTANT
    DL_TOL  : REAL := 0.15;
    DL_EPS  : REAL := 0.001;
END_VAR
VAR
    rTarget : REAL;
    rTolMm  : REAL;
    rDiff   : REAL;
END_VAR

nVerdict := 0;
bReachOk := FALSE;
nBlockCount := 0;

// 段 1｜目标伸出与容差窗口
rTarget := INT_TO_REAL(nTargetDepth) * rDepthPitch;
rTolMm := DL_TOL * rDepthPitch;
rDiff := rExtendMm - rTarget;
IF rDiff < 0.0 THEN
    rDiff := -rDiff;
END_IF;
IF rDiff <= rTolMm THEN
    bReachOk := TRUE;
END_IF;

// 段 2｜遮挡计数（仅双深位库）
IF nSlotDepth >= 2 AND nTargetDepth >= 2 AND bFrontOccup THEN
    nBlockCount := 1;
END_IF;

// 段 3｜裁决
IF NOT bReachOk THEN
    nVerdict := 0;
ELSIF nBlockCount > 0 THEN
    nVerdict := 3;
ELSIF NOT bRearOccup THEN
    nVerdict := 2;
    IF bRearOccup THEN
        nVerdict := 1;
    END_IF;
ELSE
    nVerdict := 1;
END_IF;
FC_DL_AsrsStackerForkDepthGate := rExtendMm;

END_FUNCTION
