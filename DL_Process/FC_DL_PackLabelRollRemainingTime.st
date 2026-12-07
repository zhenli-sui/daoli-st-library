(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackLabelRollRemainingTime
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·包装·贴标
 * 功能 (Function)       :
 *   标签卷余量折算可运行分钟：剩余张数 × 贴标周期 / 贴标头数。
 *   为什么按“时间”报而不是按“张数”：换卷动作要人去做，人关心的是还有几分钟，
 *   张数只在算采购时有意义。按时间报才能让换卷发生在停机窗口内。
 *   多贴标头要除以头数：双头机同一条线两倍吞吐，张数不变时间减半。
 *   低于 10 min 置 bLow，供上位机提前请求换卷；不做自动停机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 18354、ISA-95 第 2 层作业调度、贴标机厂商维护手册（换卷节拍）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nHeads≥1、fCycleS>0；张数为 0 时时间给 0 且 bLow=TRUE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nLabelsLeft   : INT                      ｜ 剩余标签张数
// [IN  ] fCycleS       : REAL                     ｜ 单件贴标周期 s（0.1..60）
// [IN  ] nHeads        : INT                      ｜ 贴标头数（1..4）
// [IN  ] fLowMin       : REAL                     ｜ 低余量阈值 分钟（典型 10）
// [OUT ] fMinLeft      : REAL                     ｜ 可运行分钟
// [OUT ] bLow          : BOOL                     ｜ 低于阈值
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: min = labels×cycle / 60 / heads
// 调用示例 / usage:
//   bOk := FC_DL_PackLabelRollRemainingTime(nLabelsLeft := 480, fCycleS := 2.5, nHeads := 2,
//            fLowMin := 10.0, fMinLeft => fM, bLow => bL, bOk => bV);
//   // 480×2.5/60/2 = 10.0 min → 正好在阈值上，需立即安排换卷
// 扫描周期 / scan:  每 30 s 刷一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackLabelRollRemainingTime : BOOL
VAR_INPUT
    nLabelsLeft    : INT;
    fCycleS        : REAL;
    nHeads         : INT;
    fLowMin        : REAL;
END_VAR
VAR_OUTPUT
    fMinLeft       : REAL;
    bLow           : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fMinLeft := 0.0; bLow := FALSE;
IF (nLabelsLeft < 0) OR (fCycleS <= 0.0) OR (fCycleS > 60.0) THEN
    FC_DL_PackLabelRollRemainingTime := FALSE;
    RETURN;
END_IF;
IF (nHeads < 1) OR (nHeads > 4) OR (fLowMin < 0.0) THEN
    FC_DL_PackLabelRollRemainingTime := FALSE;
    RETURN;
END_IF;

fMinLeft := INT_TO_REAL(nLabelsLeft) * fCycleS / 60.0 / INT_TO_REAL(nHeads);
bLow := (fMinLeft <= fLowMin);
bOk := TRUE;
FC_DL_PackLabelRollRemainingTime := bOk;
END_FUNCTION
