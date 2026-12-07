(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogWavePickGap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·物流仓储·拣选
 * 功能 (Function)       :
 *   波次拣选进度双口径：按行（SKU 行）与按件（实物件）分别算完成率与缺口。
 *   为什么必须双口径：一行 1 件与一行 500 件，按行算都是 1；只报行完成率会在
 *   “大单还没拣”时显示 95 % 完成，发货直接延误。
 *   缺口按件给，因为装车能力、工时都是按件算的；行口径只用来判断拣货单是否走完。
 *   件完成率与行完成率差异超过 20 个百分点置 bUnbalanced，提示波次构成失衡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 18354、ISA-95 第 2 层作业执行、WMS 波次管理实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 总数>0；完成数不得超总数；输出两个百分比与件缺口
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nLineTotal    : INT                      ｜ 总行数（>0）
// [IN  ] nLineDone     : INT                      ｜ 已完成行数
// [IN  ] nPcsTotal     : INT                      ｜ 总件数（>0）
// [IN  ] nPcsDone      : INT                      ｜ 已完成件数
// [OUT ] fLinePct      : REAL                     ｜ 行完成率 %
// [OUT ] fPcsPct       : REAL                     ｜ 件完成率 %
// [OUT ] nPcsGap       : INT                      ｜ 件缺口
// [OUT ] bUnbalanced   : BOOL                     ｜ 两口径差 >20 个百分点
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: line% = done/total×100；pcs% = done/total×100；unbalanced=|Δ|>20
// 调用示例 / usage:
//   bOk := FC_DL_LogWavePickGap(nLineTotal := 200, nLineDone := 190, nPcsTotal := 5000, nPcsDone := 2600,
//            fLinePct => fL, fPcsPct => fP, nPcsGap => nG, bUnbalanced => bU, bOk => bV);
//   // 行 95 %、件 52 % → 差 43 个百分点，大单未拣，发货会延误
// 扫描周期 / scan:  波次执行中每 5 min 刷新；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogWavePickGap : BOOL
VAR_INPUT
    nLineTotal     : INT;
    nLineDone      : INT;
    nPcsTotal      : INT;
    nPcsDone       : INT;
END_VAR
VAR_OUTPUT
    fLinePct       : REAL;
    fPcsPct        : REAL;
    nPcsGap        : INT;
    bUnbalanced    : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fDif           : REAL;
END_VAR
bOk := FALSE; fLinePct := 0.0; fPcsPct := 0.0; nPcsGap := 0; bUnbalanced := FALSE;
IF (nLineTotal <= 0) OR (nPcsTotal <= 0) THEN
    FC_DL_LogWavePickGap := FALSE;
    RETURN;
END_IF;
IF (nLineDone < 0) OR (nLineDone > nLineTotal) OR (nPcsDone < 0) OR (nPcsDone > nPcsTotal) THEN
    FC_DL_LogWavePickGap := FALSE;
    RETURN;
END_IF;

fLinePct := INT_TO_REAL(nLineDone) / INT_TO_REAL(nLineTotal) * 100.0;
fPcsPct := INT_TO_REAL(nPcsDone) / INT_TO_REAL(nPcsTotal) * 100.0;
nPcsGap := nPcsTotal - nPcsDone;

fDif := fLinePct - fPcsPct;
IF fDif < 0.0 THEN
    fDif := -fDif;
END_IF;
bUnbalanced := (fDif > 20.0);
bOk := TRUE;
FC_DL_LogWavePickGap := bOk;
END_FUNCTION
