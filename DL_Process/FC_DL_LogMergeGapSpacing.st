(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogMergeGapSpacing
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·物流仓储·输送合流
 * 功能 (Function)       :
 *   两条输送线合流的最小安全间距：按主线速度 × 检测/放行响应时间，加机械余量。
 *   为什么按“速度×响应时间”算而不是固定 300 mm：高速线（1.5 m/s）在 200 ms 的
 *   检测延时里已经走了 300 mm，固定间距在高速段必然追尾。
 *   输出建议间距与当前实际间距的裕度，裕度为负即报警；不改线速（改线速是控制层的事）。
 *   两线速度不等时按较快者算：追尾由快的那条决定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；FEM 9.851、GB/T 18354、输送机厂商设计手册（合流间距）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 速度>0；间距 = 速度×响应时间 + 机械余量；速度取两线较大值
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSpeed1       : REAL                     ｜ 线 1 速度 m/s（0.05..3）
// [IN  ] fSpeed2       : REAL                     ｜ 线 2 速度 m/s（0.05..3）
// [IN  ] fRespS        : REAL                     ｜ 检测与放行响应时间 s（0.02..1.0）
// [IN  ] fMarginM      : REAL                     ｜ 机械余量 m（0.05..0.5）
// [IN  ] fActualGapM   : REAL                     ｜ 实际设置间距 m
// [OUT ] fReqGapM      : REAL                     ｜ 所需最小间距 m
// [OUT ] fSlackM       : REAL                     ｜ 裕度 m（负=不足）
// [OUT ] bOk2          : BOOL                     ｜ 间距满足要求
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: v = max(v1,v2)；gap_req = v×t_resp + margin；slack = actual − req
// 调用示例 / usage:
//   bOk := FC_DL_LogMergeGapSpacing(fSpeed1 := 1.2, fSpeed2 := 0.8, fRespS := 0.2,
//            fMarginM := 0.15, fActualGapM := 0.50,
//            fReqGapM => fR, fSlackM => fS, bOk2 => bG, bOk => bV);
//   // 1.2×0.2+0.15 = 0.39 m 需要；实设 0.50 → 裕度 +0.11，满足
// 扫描周期 / scan:  设计或改线速时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogMergeGapSpacing : BOOL
VAR_INPUT
    fSpeed1        : REAL;
    fSpeed2        : REAL;
    fRespS         : REAL;
    fMarginM       : REAL;
    fActualGapM    : REAL;
END_VAR
VAR_OUTPUT
    fReqGapM       : REAL;
    fSlackM        : REAL;
    bOk2           : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fV             : REAL;
    fNeed          : REAL;
END_VAR
bOk := FALSE; fReqGapM := 0.0; fSlackM := 0.0; bOk2 := FALSE;
IF (fSpeed1 < 0.05) OR (fSpeed1 > 3.0) OR (fSpeed2 < 0.05) OR (fSpeed2 > 3.0) THEN
    FC_DL_LogMergeGapSpacing := FALSE;
    RETURN;
END_IF;
IF (fRespS < 0.02) OR (fRespS > 1.0) OR (fMarginM < 0.05) OR (fMarginM > 0.5) THEN
    FC_DL_LogMergeGapSpacing := FALSE;
    RETURN;
END_IF;
IF fActualGapM < 0.0 THEN
    FC_DL_LogMergeGapSpacing := FALSE;
    RETURN;
END_IF;

fV := fSpeed1;
IF fSpeed2 > fV THEN
    fV := fSpeed2;
END_IF;

fNeed := fV * fRespS + fMarginM;
fReqGapM := fNeed;
fSlackM := fActualGapM - fNeed;
bOk2 := (fSlackM >= 0.0);
bOk := TRUE;
FC_DL_LogMergeGapSpacing := bOk;
END_FUNCTION
