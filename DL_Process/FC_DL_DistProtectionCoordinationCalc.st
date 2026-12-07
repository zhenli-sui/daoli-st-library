(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistProtectionCoordinationCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（保护选择性）
 * 功能 (Function)       :
 *   上下级保护的选择性校核：上级（变电所出线）与下级（车间配电）用同一故障电流时，
 *   两者动作时间差是否够、电流定值比是否落在 1.5 倍以上、CT 变比折算后是否还成立。
 *   越级跳闸在现场八成不是整定错，而是「上级定时限太短」或「下级 CT 变比选大了」
 *   导致折算到一次侧的定值比不足。本件把这两件事一次算清。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60364-4-43（过电流保护与选择性）、
 *                         GB/T 16895.5、DL/T 584 3kV~110kV 电网继电保护装置运行整定规程
 *                         （时间级差 0.3 s、电流配合系数 1.1~1.5）；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 定值按一次侧安培给；CT 变比按「一次/二次」比值给（如 200/5 = 40）；
 *                         故障电流为流过两级保护的同一电流（最大运行方式）；
 *                         时间级差为上级时间减下级时间，须 >= tMargin
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   Ipu_up = Ipu_up_sec × CTup        折算到一次侧 [A]
//   k_i    = Ipu_up / Ipu_dn           电流配合系数（>= kMin 才有选择性）
//   dt     = t_up - t_dn               时间级差 [s]（>= tMargin）
//   判据：k_i >= kMin 且 dt >= tMargin 且 I_fault >= k_i_margin × Ipu_up → 选择性成立
// 调用示例 / usage:
//   bOk := FC_DL_DistProtectionCoordinationCalc(rIpuUpSec := 5.0, rCtUpRatio := 40.0,
//           rIpuDnSec := 100.0, rCtDnRatio := 10.0, rTFaultA := 4200.0,
//           rTUpS := 0.5, rTDnS := 0.1, rKMin := 1.5, rTMarginS := 0.3,
//           rKi => rK, bTimeOk => bT, bSelective => bSel);
// 扫描周期 / 按需（整定计算与定值变更时一次计算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；须与整定计算书比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistProtectionCoordinationCalc : BOOL
VAR_INPUT
    rIpuUpSec  : REAL;  // 上级定值（二次侧）[A]
    rCtUpRatio : REAL;  // 上级 CT 变比（一次/二次）
    rIpuDnSec  : REAL;  // 下级定值（二次侧）[A]
    rCtDnRatio : REAL;  // 下级 CT 变比
    rTFaultA   : REAL;  // 故障电流（一次侧）[A]
    rTUpS      : REAL;  // 上级动作时间 [s]
    rTDnS      : REAL;  // 下级动作时间 [s]
    rKMin      : REAL;  // 电流配合系数下限（典型 1.5）
    rTMarginS  : REAL;  // 时间级差要求 [s]（典型 0.3）
END_VAR
VAR_OUTPUT
    rKi       : REAL;  // 实际电流配合系数
    rUpPuA    : REAL;  // 上级一次侧定值 [A]
    rDnPuA    : REAL;  // 下级一次侧定值 [A]
    rDtS      : REAL;  // 实际时间级差 [s]
    bTimeOk   : BOOL;  // TRUE = 时间级差满足
    bCurrentOk: BOOL;  // TRUE = 电流配合满足且有足够故障电流
    bSelective: BOOL;  // TRUE = 选择性成立
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 0.0001;
END_VAR

// 段 1｜预置
rKi := 0.0;
rUpPuA := 0.0;
rDnPuA := 0.0;
rDtS := 0.0;
bTimeOk := FALSE;
bCurrentOk := FALSE;
bSelective := FALSE;

IF (rCtUpRatio > DL_EPS) AND (rCtDnRatio > DL_EPS) AND (rIpuDnSec > DL_EPS) THEN
    // 段 2｜折算到一次侧
    rUpPuA := rIpuUpSec * rCtUpRatio;
    rDnPuA := rIpuDnSec * rCtDnRatio;

    // 段 3｜电流配合（上级定值必须高于下级，且下级定值低于故障电流）
    IF rDnPuA > DL_EPS THEN
        rKi := rUpPuA / rDnPuA;
    END_IF;
    bCurrentOk := (rKi >= rKMin) AND (rTFaultA >= rDnPuA);

    // 段 4｜时间级差
    rDtS := rTUpS - rTDnS;
    bTimeOk := rDtS >= rTMarginS;

    bSelective := bCurrentOk AND bTimeOk;
END_IF;

FC_DL_DistProtectionCoordinationCalc := bSelective;
END_FUNCTION
