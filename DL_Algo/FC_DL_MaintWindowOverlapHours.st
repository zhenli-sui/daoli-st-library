(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintWindowOverlapHours
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·维护窗口与日历
 * 功能 (Function)       :
 *   维护窗口跨零点重叠判定：两个维护窗口各自给出起始小时与时长（可跨零点），
 *      在 24 h 日历上环形展开后求重叠小时数。
 *      为什么不能直接比较起止时刻：夜班窗口 22:00+6h 实际表示 22..28（次日 4 点），
 *      直接比 22>1 会把"重叠 3 h"算成"0 h"，排班冲突被静默放过。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 维护窗口约定、ISO 55000 资产管理（维护计划）、环形日历展开法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入两个窗口的起始小时与时长，环形展开后输出重叠小时与是否重叠
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWin1StartH    : INT      ｜ 窗口1起始 h
// [IN  ] nWin1DurH      : INT      ｜ 窗口1时长 h
// [IN  ] nWin2StartH    : INT      ｜ 窗口2起始 h
// [IN  ] nWin2DurH      : INT      ｜ 窗口2时长 h
// [OUT ] nOverlapH      : INT      ｜ 重叠小时
// [OUT ] bOverlap       : BOOL     ｜ 存在重叠
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] nE1            : INT      ｜ 窗口1结束时刻
// [LOC ] nOv            : INT      ｜ 单次展开重叠
// [LOC ] nLo            : INT      ｜ 本次展开左端
// [LOC ] nHi            : INT      ｜ 本次展开右端
// [LOC ] nSt            : INT      ｜ 交集左端
// [LOC ] nEn            : INT      ｜ 交集右端
// [LOC ] nBest          : INT      ｜ 最大重叠
// [LOC ] k              : INT      ｜ 展开偏移
// 计算口径 / formula:
//   e1=s1+d1；对 k∈{−24,0,+24} 求 ov_k = min(e1, s2+k+d2) − max(s1, s2+k)；重叠 = max(0, max_k ov_k)
// 调用示例 / usage:
//   bV := FC_DL_MaintWindowOverlapHours(nWin1StartH := 22, nWin1DurH := 6, nWin2StartH := 1,
//                 nWin2DurH := 4, nOverlapH => 3, bOverlap => TRUE,
//                 bOk => TRUE);
//         // 22..28 与次日 1..5 重叠 3 h：nOverlapH=3、bOverlap=TRUE：nOverlapH=3；bOverlap=TRUE；bOk=TRUE
// 扫描周期 / scan:  排班/维护计划编制时调用；每日一次或计划变更时一次，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintWindowOverlapHours : BOOL
VAR_INPUT
    nWin1StartH    : INT                     ;  // 窗口1起始 h / Window1 start
    nWin1DurH      : INT                     ;  // 窗口1时长 h / Window1 hours
    nWin2StartH    : INT                     ;  // 窗口2起始 h / Window2 start
    nWin2DurH      : INT                     ;  // 窗口2时长 h / Window2 hours
END_VAR
VAR_OUTPUT
    nOverlapH      : INT                     ;  // 重叠小时 / Overlap hours
    bOverlap       : BOOL                    ;  // 存在重叠 / Overlap
    bOk            : BOOL                    ;  // 输入有效 / Valid
END_VAR
VAR
    nE1            : INT                     ;  // 窗口1结束时刻 / End 1
    nOv            : INT                     ;  // 单次展开重叠 / Overlap scratch
    nLo            : INT                     ;  // 本次展开左端 / Shifted low
    nHi            : INT                     ;  // 本次展开右端 / Shifted high
    nSt            : INT                     ;  // 交集左端 / Intersection start
    nEn            : INT                     ;  // 交集右端 / Intersection end
    nBest          : INT                     ;  // 最大重叠 / Best overlap
    k              : INT                     ;  // 展开偏移 / Shift
END_VAR
VAR CONSTANT
    DL_B5_DAY_H               : INT      := 24               ;  // 日历小时数 / Hours per day
END_VAR
(* 段 0：出口预置 *)
FC_DL_MaintWindowOverlapHours := FALSE;
nOverlapH := 0; bOverlap := FALSE; bOk := FALSE;
nBest := 0;
nE1 := 0;

(* 段 1：域闸 *)
IF (nWin1StartH < 0) OR (nWin1StartH > 23) THEN RETURN; END_IF;
IF (nWin2StartH < 0) OR (nWin2StartH > 23) THEN RETURN; END_IF;
IF (nWin1DurH < 0) OR (nWin1DurH > DL_B5_DAY_H) THEN RETURN; END_IF;
IF (nWin2DurH < 0) OR (nWin2DurH > DL_B5_DAY_H) THEN RETURN; END_IF;

(* 段 2：窗口 1 展开为 [s1, s1+d1) *)
nE1 := nWin1StartH + nWin1DurH;

(* 段 3：窗口 2 按 -24 / 0 / +24 三次环形展开，交集 = min(右端) - max(左端) *)
k := -DL_B5_DAY_H;
nLo := nWin2StartH + k;
nHi := nLo + nWin2DurH;
IF (nE1 > nLo) AND (nHi > nWin1StartH) THEN
    nSt := nWin1StartH; IF nLo > nSt THEN nSt := nLo; END_IF;
    nEn := nE1;         IF nHi < nEn THEN nEn := nHi; END_IF;
    nOv := nEn - nSt;
    IF nOv > nBest THEN nBest := nOv; END_IF;
END_IF;
k := 0;
nLo := nWin2StartH + k;
nHi := nLo + nWin2DurH;
IF (nE1 > nLo) AND (nHi > nWin1StartH) THEN
    nSt := nWin1StartH; IF nLo > nSt THEN nSt := nLo; END_IF;
    nEn := nE1;         IF nHi < nEn THEN nEn := nHi; END_IF;
    nOv := nEn - nSt;
    IF nOv > nBest THEN nBest := nOv; END_IF;
END_IF;
k := DL_B5_DAY_H;
nLo := nWin2StartH + k;
nHi := nLo + nWin2DurH;
IF (nE1 > nLo) AND (nHi > nWin1StartH) THEN
    nSt := nWin1StartH; IF nLo > nSt THEN nSt := nLo; END_IF;
    nEn := nE1;         IF nHi < nEn THEN nEn := nHi; END_IF;
    nOv := nEn - nSt;
    IF nOv > nBest THEN nBest := nOv; END_IF;
END_IF;

(* 段 4：出口 *)
IF nBest < 0 THEN nBest := 0; END_IF;
IF nBest > DL_B5_DAY_H THEN nBest := DL_B5_DAY_H; END_IF;
nOverlapH := nBest;
bOverlap := nBest > 0;
bOk := TRUE;

FC_DL_MaintWindowOverlapHours := bOverlap;
END_FUNCTION
