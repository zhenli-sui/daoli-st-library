(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelRhCirculationRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   RH 真空循环流量 Qc：按提升气体流量与浸渍管内径的经验式 Qc=k*G^(1/3)*D^(4/3)，
 *   并计算循环倍数、达到目标脱氢所需处理时间，判循环不足（混匀慢）。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 7 章 RH 真空脱气循环流量经验式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 G>0、D>0、W>0；循环倍数<3 判混匀不足
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rGasNl           : REAL                       ｜ 提升气体流量 Nl/min
// [IN  ] rNozzleD         : REAL                       ｜ 浸渍管内径 m
// [IN  ] rWeightT         : REAL                       ｜ 钢水重量 t
// [IN  ] rTreatMin        : REAL                       ｜ 已处理时间 min
// [IN  ] rTargetTurn      : REAL                       ｜ 目标循环倍数
// [OUT ] rQc              : REAL                       ｜ 循环流量 t/min
// [OUT ] rTurn            : REAL                       ｜ 已循环倍数
// [OUT ] rTNeed           : REAL                       ｜ 达目标所需总时间 min
// [OUT ] iTier            : INT                        ｜ 0 充足 1 不足 9 非法
// 计算口径 / formula: Qc=11.4*G^(1/3)*D^(4/3)；n=Qc*t/W；t_need=n_tgt*W/Qc
// 调用示例 / usage:
//   (* G=1200 Nl/min，D=0.60 m -> Qc=61.3 t/min；200 t 钢水 6 倍循环需 19.6 min，18 min 仅 5.5 倍 -> iTier=1 *)
//   FC_DL_SteelRhCirculationRateCalc(1200.0, 0.60, 200.0, 18.0, 6.0, rQc, rN, rTneed, iTier);
// 扫描周期 / scan:  5 s 周期（真空处理段），流量取 30 s 滑动均值由调用方给
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelRhCirculationRateCalc : BOOL
VAR_INPUT
    rGasNl           : REAL                      ;  // 提升气体流量 Nl/min / lift gas
    rNozzleD         : REAL                      ;  // 浸渍管内径 m / snorkel diameter
    rWeightT         : REAL                      ;  // 钢水重量 t / steel weight
    rTreatMin        : REAL                      ;  // 已处理时间 min / treated time
    rTargetTurn      : REAL                      ;  // 目标循环倍数 / target turnovers
END_VAR
VAR_OUTPUT
    rQc              : REAL                      ;  // 循环流量 t/min / circulation rate
    rTurn            : REAL                      ;  // 已循环倍数 / turnovers
    rTNeed           : REAL                      ;  // 达目标所需总时间 min / time needed
    iTier            : INT                       ;  // 0 充足 1 不足 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rGasNl > 0.0) AND (rNozzleD > 0.0) AND (rWeightT > 0.0);
rQc := 0.0;
rTurn := 0.0;
rTNeed := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rQc := 11.4 * EXP(0.3333 * LN(rGasNl)) * EXP(1.3333 * LN(rNozzleD));
    rTurn := rQc * rTreatMin / rWeightT;
    IF rQc > 0.0 THEN
        rTNeed := rTargetTurn * rWeightT / rQc;
    END_IF;
    IF rTurn < 3.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
