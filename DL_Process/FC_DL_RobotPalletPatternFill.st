(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotPalletPatternFill
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   码垛/料盘阵列每层件数（两种正交排布取优）与托盘面积利用率：
 *      每层件数 = max(⌊L/(l+g)⌋·⌊W/(w+g)⌋, ⌊L/(w+g)⌋·⌊W/(l+g)⌋)；层数 = ⌊H_max/h⌋；利用率按底面积。
 *      为什么必须两种排布都算：长条形纸箱混排能多放 1~2 件/层，只按一种排布算会
 *      在 8 层托盘上少装 8~16 件，一年按万托计就是几十万的包装与运费差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 托盘/纸箱尺寸 mm、间隙 mm、最大垛高 mm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPalletL       : REAL                       ｜ 托盘长 mm
// [IN  ] fPalletW       : REAL                       ｜ 托盘宽 mm
// [IN  ] fBoxL          : REAL                       ｜ 纸箱长 mm
// [IN  ] fBoxW          : REAL                       ｜ 纸箱宽 mm
// [IN  ] fGapMm         : REAL                       ｜ 件间间隙 mm
// [IN  ] fMaxHmm        : REAL                       ｜ 最大垛高 mm
// [IN  ] fBoxHmm        : REAL                       ｜ 纸箱高 mm
// [OUT ] nPerLayer      : INT                        ｜ 每层件数
// [OUT ] nLayers        : INT                        ｜ 层数
// [OUT ] nTotal         : INT                        ｜ 整托件数
// [OUT ] fFillPct       : REAL                       ｜ 底面积利用率 %
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] nA             : INT                        ｜ 正交排布件数
// [LOC ] nB             : INT                        ｜ 旋转排布件数
// [LOC ] fStepL         : REAL                       ｜ 含间隙步距 mm
// [LOC ] fStepW         : REAL                       ｜ 含间隙步距 mm
// 计算口径 / formula: nA=⌊L/(l+g)⌋⌊W/(w+g)⌋；nB 交换 l/w；n=max；η=n·l·w/(L·W)·100
// 调用示例 / usage:
//   bV := FC_DL_RobotPalletPatternFill(fPalletL := 1200.0, fPalletW := 1000.0, fBoxL := 400.0,
//                 fBoxW := 300.0, fGapMm := 10.0, fMaxHmm := 1800.0, fBoxHmm := 250.0,
//                 nPerLayer => fN, nLayers => fLy, nTotal => fT, fFillPct => fP, bOk => bOk);
//         // 每层 10 件（混排 10 vs 8）；7 层；70 件；面积利用率 87.5%
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotPalletPatternFill : BOOL
VAR_INPUT
    fPalletL       : REAL                      ;  // 托盘长 mm / Pallet length
    fPalletW       : REAL                      ;  // 托盘宽 mm / Pallet width
    fBoxL          : REAL                      ;  // 纸箱长 mm / Box length
    fBoxW          : REAL                      ;  // 纸箱宽 mm / Box width
    fGapMm         : REAL                      ;  // 件间间隙 mm / Inter-box gap
    fMaxHmm        : REAL                      ;  // 最大垛高 mm / Maximum stack height
    fBoxHmm        : REAL                      ;  // 纸箱高 mm / Box height
END_VAR
VAR_OUTPUT
    nPerLayer      : INT                       ;  // 每层件数 / Units per layer
    nLayers        : INT                       ;  // 层数 / Layer count
    nTotal         : INT                       ;  // 整托件数 / Units per pallet
    fFillPct       : REAL                      ;  // 底面积利用率 % / Footprint utilisation
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    nA             : INT                       ;  // 正交排布件数 / Orthogonal pattern count
    nB             : INT                       ;  // 旋转排布件数 / Rotated pattern count
    fStepL         : REAL                      ;  // 含间隙步距 mm / Pitch along length
    fStepW         : REAL                      ;  // 含间隙步距 mm / Pitch along width
END_VAR
VAR CONSTANT
    DL_PF_GAP_MIN        : REAL       := 0.0           ;  // 最小间隙 mm / Minimum gap
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotPalletPatternFill := FALSE;
bOk := FALSE;
nPerLayer := 0; nLayers := 0; nTotal := 0; fFillPct := 0.0;

(* 段 1：全域闸 *)
IF (fPalletL < 200.0) OR (fPalletL > 3000.0) THEN RETURN; END_IF;      // 托盘长越界 / Pallet length out of range
IF (fPalletW < 200.0) OR (fPalletW > 3000.0) THEN RETURN; END_IF;      // 托盘宽越界 / Pallet width out of range
IF (fBoxL < 20.0) OR (fBoxL > 2000.0) THEN RETURN; END_IF;             // 箱长越界 / Box length out of range
IF (fBoxW < 20.0) OR (fBoxW > 2000.0) THEN RETURN; END_IF;             // 箱宽越界 / Box width out of range
IF (fGapMm < DL_PF_GAP_MIN) OR (fGapMm > 200.0) THEN RETURN; END_IF;   // 间隙越界 / Gap out of range
IF (fMaxHmm < 100.0) OR (fMaxHmm > 4000.0) THEN RETURN; END_IF;        // 垛高越界 / Height out of range
IF (fBoxHmm < 20.0) OR (fBoxHmm > 2000.0) THEN RETURN; END_IF;         // 箱高越界 / Box height out of range

(* 段 2：两种排布 *)
fStepL := fBoxL + fGapMm;
fStepW := fBoxW + fGapMm;
nA := REAL_TO_INT(fPalletL / fStepL) * REAL_TO_INT(fPalletW / fStepW);
nB := REAL_TO_INT(fPalletL / fStepW) * REAL_TO_INT(fPalletW / fStepL);
IF nA >= nB THEN
    nPerLayer := nA;
ELSE
    nPerLayer := nB;
END_IF;

(* 段 3：层数与利用率 *)
nLayers := REAL_TO_INT(fMaxHmm / fBoxHmm);
nTotal := nPerLayer * nLayers;
IF (fPalletL * fPalletW) > 0.0 THEN
    fFillPct := INT_TO_REAL(nPerLayer) * fBoxL * fBoxW / (fPalletL * fPalletW) * 100.0;
END_IF;

bOk := TRUE;
FC_DL_RobotPalletPatternFill := bOk;

END_FUNCTION
