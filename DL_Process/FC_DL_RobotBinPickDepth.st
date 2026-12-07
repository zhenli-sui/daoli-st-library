(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotBinPickDepth
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   料箱逐层抓取的伸入深度与剩余层数：
 *      抓取深度 = 层号×层高；所需夹爪长度 ≥ 深度 + 让位间隙；剩余层 = 箱深/层高 − 已取层。
 *      为什么不能按固定深度抓：深箱满料时抓顶层浅、越到底抓得越深，固定深度会在第 3 层以后
 *      夹爪撞箱壁或够不到件，是"抓空率突然升高"的典型成因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 箱深 mm、层高 mm、当前层号（1=顶层）、夹爪有效长度 mm、让位间隙 mm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBinDepthMm    : REAL                       ｜ 料箱内深 mm
// [IN  ] fLayerHmm      : REAL                       ｜ 单层高度 mm
// [IN  ] fLayerIdx      : INT                        ｜ 当前层号（1=顶层）
// [IN  ] fGripLenMm     : REAL                       ｜ 夹爪有效长度 mm
// [IN  ] fClearMm       : REAL                       ｜ 让位间隙 mm
// [OUT ] fPickZmm       : REAL                       ｜ 抓取面深度 mm
// [OUT ] fNeedLenMm     : REAL                       ｜ 所需夹爪长度 mm
// [OUT ] nRemainLayer   : INT                        ｜ 取走后剩余层数
// [OUT ] bReach         : BOOL                       ｜ 夹爪长度足够
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] nTotalLayer    : INT                        ｜ 总层数
// 计算口径 / formula: z=idx·h；need=z+clear；remain=floor(H/h)−idx
// 调用示例 / usage:
//   bV := FC_DL_RobotBinPickDepth(fBinDepthMm := 400.0, fLayerHmm := 80.0, fLayerIdx := 3,
//                 fGripLenMm := 260.0, fClearMm := 15.0,
//                 fPickZmm => fZ, fNeedLenMm => fN, nRemainLayer => fR, bReach => bRc, bOk => bOk);
//         // 抓深 240 mm；需爪长 255 mm（够）；剩余 2 层
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotBinPickDepth : BOOL
VAR_INPUT
    fBinDepthMm    : REAL                      ;  // 料箱内深 mm / Bin inner depth
    fLayerHmm      : REAL                      ;  // 单层高度 mm / Layer height
    fLayerIdx      : INT                       ;  // 当前层号（1=顶层） / Layer index from the top
    fGripLenMm     : REAL                      ;  // 夹爪有效长度 mm / Effective gripper length
    fClearMm       : REAL                      ;  // 让位间隙 mm / Clearance
END_VAR
VAR_OUTPUT
    fPickZmm       : REAL                      ;  // 抓取面深度 mm / Pick depth below bin top
    fNeedLenMm     : REAL                      ;  // 所需夹爪长度 mm / Required gripper length
    nRemainLayer   : INT                       ;  // 取走后剩余层数 / Remaining layers
    bReach         : BOOL                      ;  // 夹爪长度足够 / Gripper long enough
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    nTotalLayer    : INT                       ;  // 总层数 / Total layers
END_VAR
VAR CONSTANT
    DL_BP_MIN_LAYER      : REAL       := 5.0           ;  // 最小层高 mm / Minimum layer height
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotBinPickDepth := FALSE;
bOk := FALSE; bReach := FALSE;
fPickZmm := 0.0; fNeedLenMm := 0.0; nRemainLayer := 0;

(* 段 1：全域闸 *)
IF (fBinDepthMm < 50.0) OR (fBinDepthMm > 1500.0) THEN RETURN; END_IF;  // 箱深越界 / Depth out of range
IF (fLayerHmm < DL_BP_MIN_LAYER) OR (fLayerHmm > 400.0) THEN RETURN; END_IF; // 层高越界 / Layer height out of range
IF (fLayerIdx < 1) THEN RETURN; END_IF;                                 // 层号非法 / Layer index invalid
IF (fGripLenMm < 20.0) OR (fGripLenMm > 1200.0) THEN RETURN; END_IF;    // 爪长越界 / Gripper out of range
IF (fClearMm < 0.0) OR (fClearMm > 100.0) THEN RETURN; END_IF;          // 间隙越界 / Clearance out of range

(* 段 2：总层数与抓深 *)
nTotalLayer := REAL_TO_INT(fBinDepthMm / fLayerHmm);
IF fLayerIdx > nTotalLayer THEN RETURN; END_IF;                         // 层号超总层 / Index beyond stack
fPickZmm := INT_TO_REAL(fLayerIdx) * fLayerHmm;
fNeedLenMm := fPickZmm + fClearMm;
nRemainLayer := nTotalLayer - fLayerIdx;

bReach := fNeedLenMm <= fGripLenMm;
bOk := TRUE;
FC_DL_RobotBinPickDepth := bOk;

END_FUNCTION
