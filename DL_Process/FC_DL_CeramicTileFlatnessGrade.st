(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicTileFlatnessGrade
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   陶瓷砖翘曲度判定与分级：以中心与四角高差折算相对翘曲（%），按 GB/T 4100 分 A/B/不合格三档。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；相对翘曲 = 高差/边长×100%，边长为对角线长度时即为对角线翘曲
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCenterMm      : REAL                     ｜ 中心点高度（mm）
// [IN  ] rCornerAvgMm   : REAL                     ｜ 四角平均高度（mm）
// [IN  ] rEdgeMm        : REAL                     ｜ 测量边长（mm）
// [IN  ] rGradeALim     : REAL                     ｜ A 档限值（%）
// [IN  ] rGradeBLim     : REAL                     ｜ B 档限值（%）
// [OUT ] rWarpPct       : REAL                     ｜ 相对翘曲（%）
// [OUT ] nGrade         : INT                      ｜ 等级 1=A 2=B 0=不合格
// [OUT ] bConcave       : BOOL                     ｜ 凹翘（中心低于四角）
// [OUT ] rDiffMm        : REAL                     ｜ 高差（mm）
// [LOC ] rDiff          : REAL                     ｜ 高差
// [LOC ] rAbsPct        : REAL                     ｜ 绝对值百分比
// 计算口径 / formula:
//   diff=center-corner_avg；warp=|diff|/edge*100；grade 按 A/B 限值
// 调用示例 / usage:
//   r := FC_DL_CeramicTileFlatnessGrade(rCenterMm := 0.45, rCornerAvgMm := 0.0, rEdgeMm := 600.0,
//                rGradeALim := 0.1, rGradeBLim := 0.2, rWarpPct => 0.075,
//                nGrade => 1, bConcave => FALSE, rDiffMm => 0.45);
//   // 高差 0.45 mm / 600 mm → 0.075%，判 A 档 → rWarpPct=0.075；nGrade=1；bConcave=FALSE；rDiffMm=0.45
// 扫描周期 / scan:  每片或每 20 片抽检一次；测量需在成品冷却至室温后 30 min 以上
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicTileFlatnessGrade : BOOL
VAR_INPUT
    rCenterMm      : REAL                      ;  // 中心点高度（mm） / 
    rCornerAvgMm   : REAL                      ;  // 四角平均高度（mm） / 
    rEdgeMm        : REAL                      ;  // 测量边长（mm） / 
    rGradeALim     : REAL                      ;  // A 档限值（%） / 
    rGradeBLim     : REAL                      ;  // B 档限值（%） / 
END_VAR
VAR_OUTPUT
    rWarpPct       : REAL                      ;  // 相对翘曲（%） / 
    nGrade         : INT                       ;  // 等级 1=A 2=B 0=不合格 / 
    bConcave       : BOOL                      ;  // 凹翘（中心低于四角） / 
    rDiffMm        : REAL                      ;  // 高差（mm） / 
END_VAR
VAR
    rDiff          : REAL                      ;  // 高差 / 
    rAbsPct        : REAL                      ;  // 绝对值百分比 / 
END_VAR
VAR CONSTANT
    EDGE_MIN                  : REAL     := 1.0              ;  // 边长下限防除零 / min edge
END_VAR
rDiff := rCenterMm - rCornerAvgMm;
rDiffMm := rDiff;
bConcave := rDiff < 0.0;
IF rEdgeMm > EDGE_MIN THEN
    rAbsPct := ABS(rDiff) * 100.0 / rEdgeMm;
ELSE
    rAbsPct := 0.0;
END_IF;
rWarpPct := rAbsPct;
IF rAbsPct <= rGradeALim THEN
    nGrade := 1;
ELSIF rAbsPct <= rGradeBLim THEN
    nGrade := 2;
ELSE
    nGrade := 0;
END_IF;
END_FUNCTION
