(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShortCircuitCurrentCalc
 * 类型 (Type)           : FC（短路电流与短路容量估算：阻抗电压法）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 由变压器容量、阻抗电压百分比与低压侧额定电压，估算三相
 *                         金属性短路电流、冲击峰值与短路容量。用于校验断路器分断
 *                         能力与母排动稳定，是新建/扩容时最常见的估算需求。
 *                         现场价值：分断能力选小了一级，一次短路就是整柜报废；
 *                         用阻抗电压法可以在没有短路计算软件时给出可复核的量级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 1094.5（变压器短路阻抗
 *                         与短路电流计算）与 GB 50054（低压配电设计规范：短路电流
 *                         校验）给出的 Ik = Sn/(√3·Un·uk) 关系独立实现；
 *                         冲击系数取 1.8（低压网络常用值），已在约定中注明；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数 + SQRT。
 * 接口约定 (Contract)   : 结果为「变压器出口金属性短路」的估算值，未计入线路阻抗与
 *                         电动机反馈；rIkPeak 按 1.8 倍有效值给出，精算须按 GB 50054。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRatedKva : REAL ｜ 变压器额定容量（kVA）
// [IN   ] rUkPct    : REAL ｜ 阻抗电压百分比（如 6 表示 6%）
// [IN   ] rVoltV    : REAL ｜ 低压侧额定线电压（V）
// [IN   ] rPeakK    : REAL ｜ 冲击系数（默认 1.8，可配）
// [OUT  ] rIkKa     : REAL ｜ 三相短路电流有效值（kA）
// [OUT  ] rIkPeakKa : REAL ｜ 短路冲击电流峰值（kA）
// [OUT  ] rSkMva    : REAL ｜ 短路容量（MVA）
// [OUT  ] rZohm     : REAL ｜ 折算到低压侧的短路阻抗（Ω）
// [OUT  ] bInvalid  : BOOL ｜ 入参非法
// 计算口径 / formula: Ik = Sn/(√3·Un·uk)；Z = uk·Un²/Sn；Ssc = √3·Un·Ik
// 调用示例 / usage: FC_DL_ShortCircuitCurrentCalc(rRatedKva := 1250.0, rUkPct := 6.0,
//   rVoltV := 400.0, rPeakK := 1.8, rIkKa => rIk, rIkPeakKa => rPk,
//   rSkMva => rSsc, rZohm => rZ, bInvalid => bBad);
//   IF rIk > 断路器分断能力 THEN 判不合格 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；设计校核或参数变更时调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ShortCircuitCurrentCalc : INT
VAR_INPUT
    rRatedKva : REAL;
    rUkPct    : REAL;
    rVoltV    : REAL;
    rPeakK    : REAL;
END_VAR
VAR_OUTPUT
    rIkKa     : REAL;
    rIkPeakKa : REAL;
    rSkMva    : REAL;
    rZohm     : REAL;
    bInvalid  : BOOL;
END_VAR
VAR
    rUk   : REAL;
    rSn   : REAL;
    rUn   : REAL;
    rKp   : REAL;
    rIkA  : REAL;
END_VAR

FC_DL_ShortCircuitCurrentCalc := 0;
rIkKa := 0.0;
rIkPeakKa := 0.0;
rSkMva := 0.0;
rZohm := 0.0;
bInvalid := FALSE;

IF (rRatedKva <= 0.0) OR (rUkPct <= 0.0) OR (rVoltV <= 0.0) THEN
    bInvalid := TRUE;
    FC_DL_ShortCircuitCurrentCalc := -1;
    RETURN;
END_IF;

rUk := rUkPct / 100.0;
rSn := rRatedKva * 1000.0;                     (* VA *)
rUn := rVoltV;

rKp := rPeakK;
IF rKp <= 0.0 THEN
    rKp := 1.8;
END_IF;

(* Ik(A) = Sn / (√3 × Un × uk) *)
rIkA := rSn / (1.7320508 * rUn * rUk);
rIkKa := rIkA / 1000.0;
rIkPeakKa := rIkKa * rKp;

(* 短路容量 Ssc = √3 × Un × Ik = Sn/uk *)
rSkMva := (rSn / rUk) / 1000000.0;

(* 折算到低压侧的短路阻抗 Z = uk × Un²/Sn *)
rZohm := rUk * (rUn * rUn) / rSn;

FC_DL_ShortCircuitCurrentCalc := 1;
END_FUNCTION
