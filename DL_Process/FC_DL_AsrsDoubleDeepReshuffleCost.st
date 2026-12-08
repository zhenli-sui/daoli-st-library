(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsDoubleDeepReshuffleCost
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·仓储物流（自动化立体库 AS/RS 设备层）
 * 功能 (Function)       :
 *   双深位"倒库"代价评估：取后位箱必须先挪走前位箱，代价 = 被挡箱搬运次数 ×
 *   单次搬运时间 + 倒库占用的巷道时间。用于入库策略选择：宁可放别处，
 *   还是付这笔倒库费。给出的时间可直接进任务优先级。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 28576 货位布置与倒库作业约定、FEM 9.851 作业循环时间构成
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/DINT/BOOL
 * 接口约定 (Contract)   : 被挡箱数、单次搬运周期 s、巷道占用系数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBlockBoxes  : INT                  ｜ 被挡箱数（0~3）
// [IN  ] rMoveCycle   : REAL                 ｜ 单次搬运周期 [s]
// [IN  ] rAisleFactor : REAL                 ｜ 巷道占用系数 [1.0~1.5]
// [IN  ] rSlotValue   : REAL                 ｜ 该货位时效价值 [s]（越近月台越小）
// [OUT ] rCostSec     : REAL                 ｜ 倒库总代价 [s]
// [OUT ] bWorthIt     : BOOL                 ｜ TRUE = 代价低于时效价值
// [OUT ] nExtraMoves  : INT                  ｜ 额外搬运次数
// 计算口径 / formula:
//   额外搬运 = nBlockBoxes × 2（挪出 + 复位）
//   代价 = 额外搬运 × rMoveCycle × rAisleFactor
//   判定 bWorthIt = rCostSec <= rSlotValue
// 调用示例 / usage:
//   rCost := FC_DL_AsrsDoubleDeepReshuffleCost(nBlockBoxes := 1, rMoveCycle := 95.0,
//           rAisleFactor := 1.2, rSlotValue := 300.0,
//           rCostSec => rC, bWorthIt => bW, nExtraMoves => nM);
//     // 额外 2 次搬运 → 228 s ≤ 300 s，值得倒库
// 扫描周期 / scan: 任务下发前的策略评估（每次 1 次）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AsrsDoubleDeepReshuffleCost : REAL
VAR_INPUT
    nBlockBoxes  : INT;    // 被挡箱数
    rMoveCycle   : REAL;   // 单次搬运周期 [s]
    rAisleFactor : REAL;   // 巷道占用系数
    rSlotValue   : REAL;   // 货位时效价值 [s]
END_VAR
VAR_OUTPUT
    rCostSec     : REAL;   // 倒库代价 [s]
    bWorthIt     : BOOL;   // 是否值得
    nExtraMoves  : INT;    // 额外搬运次数
END_VAR
VAR CONSTANT
    DL_MAXBLOCK : INT := 3;
END_VAR

rCostSec := 0.0;
bWorthIt := FALSE;
nExtraMoves := 0;

// 段 1｜被挡箱数限幅
IF nBlockBoxes > 0 THEN
    IF nBlockBoxes > DL_MAXBLOCK THEN
        nExtraMoves := DL_MAXBLOCK * 2;
    ELSE
        nExtraMoves := nBlockBoxes * 2;
    END_IF;
END_IF;

// 段 2｜代价与判定
rCostSec := INT_TO_REAL(nExtraMoves) * rMoveCycle * rAisleFactor;
IF rCostSec <= rSlotValue THEN
    bWorthIt := TRUE;
END_IF;
FC_DL_AsrsDoubleDeepReshuffleCost := rCostSec;

END_FUNCTION
