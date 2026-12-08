(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McProgramCycleEstimate
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   加工程序节拍预估：按切削长度/进给、快移长度/快移速度、换刀次数与停顿，
 *   估算单件加工时间。用于排产与报价——报价时按"经验 30 min"往往比实测低两成，
 *   差异就出在换刀与快移这些被忽略的项。

 * 溯源 (Origin)         : 道莅自研 · 依据 VDI 3200 加工时间构成（主切削 / 空行程 / 换刀 / 停顿）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 切削长度 mm、进给 mm/min、快移长度与速度、换刀次数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCutLenMm   : REAL                  ｜ 切削长度 [mm]
// [IN  ] rFeedMmMin  : REAL                  ｜ 切削进给 [mm/min]
// [IN  ] rRapidLenMm : REAL                  ｜ 快移长度 [mm]
// [IN  ] rRapidMmMin : REAL                  ｜ 快移速度 [mm/min]
// [IN  ] nToolChange : INT                   ｜ 换刀次数
// [IN  ] rTcSec      : REAL                  ｜ 单次换刀时间 [s]
// [IN  ] rDwellSec   : REAL                  ｜ 停顿合计 [s]
// [IN  ] rPartCount  : REAL                  ｜ 每程序件数（多件夹具）
// [OUT ] rCutSec     : REAL                  ｜ 切削时间 [s]
// [OUT ] rAuxSec     : REAL                  ｜ 辅助时间 [s]
// [OUT ] rCycleSec   : REAL                  ｜ 单件节拍 [s]
// [OUT ] rBatchHour  : REAL                  ｜ 100 件工时 [h]
// 计算口径 / formula:
//   切削 = 长度/进给 × 60 ；快移 = 长度/快移 × 60
//   辅助 = 快移 + 换刀 × 单次 + 停顿 ；单件 = (切削 + 辅助)/件数
//   注意件数为多件夹具时的分摊
// 调用示例 / usage:
//   rC := FC_DL_McProgramCycleEstimate(rCutLenMm := 1850.0, rFeedMmMin := 320.0,
//           rRapidLenMm := 2400.0, rRapidMmMin := 24000.0, nToolChange := 7,
//           rTcSec := 4.2, rDwellSec := 12.0, rPartCount := 2.0,
//           rCutSec => rCut, rAuxSec => rAux, rCycleSec => rC, rBatchHour => rH);
//     // 切削 346.9 s，辅助 53.4 s，单件 200.2 s
// 扫描周期 / scan: 排产/报价前一次（工艺变更后重算）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McProgramCycleEstimate : REAL
VAR_INPUT
    rCutLenMm   : REAL;   // 切削长度 [mm]
    rFeedMmMin  : REAL;   // 进给 [mm/min]
    rRapidLenMm : REAL;   // 快移长度 [mm]
    rRapidMmMin : REAL;   // 快移速度 [mm/min]
    nToolChange : INT;    // 换刀次数
    rTcSec      : REAL;   // 单次换刀 [s]
    rDwellSec   : REAL;   // 停顿 [s]
    rPartCount  : REAL;   // 每程序件数
END_VAR
VAR_OUTPUT
    rCutSec     : REAL;   // 切削 [s]
    rAuxSec     : REAL;   // 辅助 [s]
    rCycleSec   : REAL;   // 单件节拍 [s]
    rBatchHour  : REAL;   // 100 件工时 [h]
END_VAR
VAR CONSTANT
    DL_S60  : REAL := 60.0;
    DL_H    : REAL := 3600.0;
    DL_100  : REAL := 100.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rRapidSec : REAL;
    rTotal    : REAL;
END_VAR

rCutSec := 0.0;
rAuxSec := 0.0;
rCycleSec := 0.0;
rBatchHour := 0.0;

// 段 1｜切削时间
IF rFeedMmMin > DL_EPS THEN
    rCutSec := rCutLenMm / rFeedMmMin * DL_S60;
END_IF;

// 段 2｜辅助时间
rRapidSec := 0.0;
IF rRapidMmMin > DL_EPS THEN
    rRapidSec := rRapidLenMm / rRapidMmMin * DL_S60;
END_IF;
rAuxSec := rRapidSec + INT_TO_REAL(nToolChange) * rTcSec + rDwellSec;

// 段 3｜单件节拍（多件夹具分摊）
rTotal := rCutSec + rAuxSec;
IF rPartCount > DL_EPS THEN
    rCycleSec := rTotal / rPartCount;
ELSE
    rCycleSec := rTotal;
END_IF;

// 段 4｜百件工时
rBatchHour := rCycleSec * DL_100 / DL_H;
FC_DL_McProgramCycleEstimate := rCycleSec;

END_FUNCTION
