(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudDieLipGap
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（口模唇间隙）
 * 功能 (Function)       :
 *   口模唇间隙与拉伸比：由成品厚度反算唇间隙，并给出拉伸比。唇间隙调小不只是"变薄"，
 *   它把拉伸比拉高，纵向取向增强、横向强度下降，薄膜易纵裂。
 * 溯源 (Origin)         : 道莅自研 · 依据 <挤出模具设计手册> 第 7 节口模间隙 与 <吹塑/流延薄膜工艺> 拉伸比定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 长度单位统一 mm；拉伸比无量纲
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rTargetThkMm  成品目标厚度 [mm]
//   rDieSwellPct  离模膨胀率 [%]（PP 约 15~25，PE 约 20~35）
//   rDrawRatio    目标拉伸比（牵引线速/出料线速）
//   rLipGapMaxMm  唇间隙机械上限 [mm]
// 计算口径 / formula:
//   gap_need = target × (1 + swell/100) × draw_ratio   考虑膨胀与拉伸的等效唇间隙
//   若 gap_need > lip_gap_max → 不可达，返回上限并置 bReach=FALSE
// 调用示例 / usage:
//   rGap := FC_DL_PlasticExtrudDieLipGap(rTargetThkMm := 0.060, rDieSwellPct := 20.0,
//           rDrawRatio := 12.0, rLipGapMaxMm := 1.20, bReach => bReach,
//           rSwellExtraMm => rExtra);
// 扫描周期 / 按需（换规格时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudDieLipGap : REAL
VAR_INPUT
    rTargetThkMm  : REAL;  // 成品厚度 [mm]
    rDieSwellPct  : REAL;  // 离模膨胀率 [%]
    rDrawRatio    : REAL;  // 目标拉伸比
    rLipGapMaxMm  : REAL;  // 唇间隙机械上限 [mm]
END_VAR
VAR_OUTPUT
    bReach        : BOOL;  // TRUE = 上限内可达
    rSwellExtraMm : REAL;  // 膨胀贡献的额外间隙 [mm]
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    rGap : REAL;
END_VAR

// 段 1｜预置
bReach := FALSE;
rSwellExtraMm := 0.0;
rGap := 0.0;

// 段 2｜膨胀量 + 拉伸比折算
IF rTargetThkMm > DL_ZERO THEN
    rSwellExtraMm := rTargetThkMm * rDieSwellPct / DL_100;
    rGap := (rTargetThkMm + rSwellExtraMm) * rDrawRatio;
    IF rGap <= rLipGapMaxMm THEN
        bReach := TRUE;
    ELSE
        rGap := rLipGapMaxMm;
    END_IF;
END_IF;

FC_DL_PlasticExtrudDieLipGap := rGap;
END_FUNCTION
