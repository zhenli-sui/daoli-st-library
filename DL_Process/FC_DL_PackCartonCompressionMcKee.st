(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackCartonCompressionMcKee
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·包装·纸箱强度
 * 功能 (Function)       :
 *   瓦楞纸箱抗压强度（BCT）按 McKee 公式估算：BCT = 5.87 × ECT × √(厚度 × 周长)。
 *   单位必须统一：McKee 原始式是英制（lb、in、lb/in），本件内部把 SI 输入换算成英制再算，
 *   最后换回牛顿。直接在公制里套 5.87 会把结果放大 3.4 倍（历史上真出过这种错）。
 *   为什么用 McKee 而不是有限元：它是纸箱行业公认的工程估算式，误差 ±15 %，
 *   用于“这箱能不能堆 5 层”足够；FEA 需要每层瓦楞的弹模，现场拿不到。
 *   安全系数 = BCT / 实际堆码载荷，低于 3 判不合格（仓储 3 倍安全系数是惯例）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 6543、McKee R.C. et al. (1963) 纸箱抗压公式、FEFCO 设计准则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : ECT kN/m、厚度与周长 mm；载荷 N；返回 BCT(N) 与安全系数
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fEctKnm       : REAL                     ｜ 边压强度 ECT kN/m（1..15）
// [IN  ] fThickMm      : REAL                     ｜ 纸板厚度 mm（1..15）
// [IN  ] fPerimMm      : REAL                     ｜ 箱体周长 mm（200..4000）
// [IN  ] fStackLoadN   : REAL                     ｜ 实际堆码载荷 N（>0）
// [OUT ] fBctN         : REAL                     ｜ 抗压强度 N
// [OUT ] fSafety       : REAL                     ｜ 安全系数 BCT/载荷
// [OUT ] bPass         : BOOL                     ｜ 安全系数 ≥3
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: 英制：BCT_lb = 5.87×ECT_lb/in×√(h_in×Z_in)；N = lb×4.4482
// 调用示例 / usage:
//   bOk := FC_DL_PackCartonCompressionMcKee(fEctKnm := 7.0, fThickMm := 4.0, fPerimMm := 1200.0,
//            fStackLoadN := 1500.0, fBctN => fB, fSafety => fS, bPass => bP, bOk => bV);
//   // ECT 7 kN/m = 40 lb/in；h 0.157 in、Z 47.2 in → BCT ≈ 5.87×40×2.72 = 639 lb = 2843 N
//   // 安全系数 2843/1500 = 1.9 < 3 → 堆 5 层不合格，需加隔板或降层
// 扫描周期 / scan:  包装设计或换规格时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackCartonCompressionMcKee : BOOL
VAR_INPUT
    fEctKnm        : REAL;
    fThickMm       : REAL;
    fPerimMm       : REAL;
    fStackLoadN    : REAL;
END_VAR
VAR_OUTPUT
    fBctN          : REAL;
    fSafety        : REAL;
    bPass          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fEctIn         : REAL;
    fHIn           : REAL;
    fZIn           : REAL;
    fLb            : REAL;
END_VAR
bOk := FALSE; fBctN := 0.0; fSafety := 0.0; bPass := FALSE;
IF (fEctKnm < 1.0) OR (fEctKnm > 15.0) OR (fThickMm < 1.0) OR (fThickMm > 15.0) THEN
    FC_DL_PackCartonCompressionMcKee := FALSE;
    RETURN;
END_IF;
IF (fPerimMm < 200.0) OR (fPerimMm > 4000.0) OR (fStackLoadN <= 0.0) THEN
    FC_DL_PackCartonCompressionMcKee := FALSE;
    RETURN;
END_IF;

// 段 1｜SI → 英制（1 lb/in = 175.13 N/m；1 in = 25.4 mm）
fEctIn := fEctKnm * 1000.0 / 175.13;
fHIn := fThickMm / 25.4;
fZIn := fPerimMm / 25.4;

// 段 2｜McKee
fLb := 5.87 * fEctIn * SQRT(fHIn * fZIn);

// 段 3｜换回牛顿并算安全系数
fBctN := fLb * 4.4482;
fSafety := fBctN / fStackLoadN;
bPass := (fSafety >= 3.0);
bOk := TRUE;
FC_DL_PackCartonCompressionMcKee := bOk;
END_FUNCTION
