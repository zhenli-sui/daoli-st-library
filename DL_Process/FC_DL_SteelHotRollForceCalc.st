(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelHotRollForceCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   热轧轧制力估算（Sims 简化式）：F=1.15*sigma*w*sqrt(R*dh)*Qp，
 *   Qp=0.8+0.35*Ld/hm；同时算轧制力矩与轧机能力利用率，判是否需减道次压下量。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · Sims 轧制力式（简化 Qp）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 sigma/w/R/dh/hm>0；利用率>0.9 判超能力
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rSigmaMpa        : REAL                       ｜ 变形抗力 MPa
// [IN  ] rWidthMm         : REAL                       ｜ 带钢宽度 mm
// [IN  ] rRollR           : REAL                       ｜ 工作辊半径 m
// [IN  ] rDraftM          : REAL                       ｜ 压下量 m
// [IN  ] rHmeanM          : REAL                       ｜ 平均厚度 m
// [IN  ] rFmaxKn          : REAL                       ｜ 轧机最大轧制力 kN
// [OUT ] rForceMn         : REAL                       ｜ 轧制力 MN
// [OUT ] rTorqueMNm       : REAL                       ｜ 轧制力矩 MN*m
// [OUT ] rUtil            : REAL                       ｜ 能力利用率 0~1+
// [OUT ] iTier            : INT                        ｜ 0 余量足 1 接近上限 2 超能力 9 非法
// [LOC ] rLd              : REAL                       ｜ 接触弧长 m
// [LOC ] rQp              : REAL                       ｜ 应力状态系数
// 计算口径 / formula: Ld=sqrt(R*dh)；Qp=0.8+0.35*Ld/hm；F=1.15*sigma*w*Ld*Qp；M=2*F*Ld*0.45
// 调用示例 / usage:
//   (* sigma=120 MPa，w=1.5 m，R=0.35 m，dh=8 mm，hm=100 mm -> F=10.79 MN，M=0.514 MN*m *)
//   FC_DL_SteelHotRollForceCalc(120.0, 1500.0, 0.35, 0.008, 0.10, 20000.0, rF, rM, rUtil, iTier);
// 扫描周期 / scan:  每道次咬入前一次（事件触发），道次内不刷新
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelHotRollForceCalc : BOOL
VAR_INPUT
    rSigmaMpa        : REAL                      ;  // 变形抗力 MPa / flow stress
    rWidthMm         : REAL                      ;  // 带钢宽度 mm / strip width
    rRollR           : REAL                      ;  // 工作辊半径 m / roll radius
    rDraftM          : REAL                      ;  // 压下量 m / draft
    rHmeanM          : REAL                      ;  // 平均厚度 m / mean thickness
    rFmaxKn          : REAL                      ;  // 轧机最大轧制力 kN / max force
END_VAR
VAR_OUTPUT
    rForceMn         : REAL                      ;  // 轧制力 MN / rolling force
    rTorqueMNm       : REAL                      ;  // 轧制力矩 MN*m / torque
    rUtil            : REAL                      ;  // 能力利用率 0~1+ / utilisation
    iTier            : INT                       ;  // 0 余量足 1 接近上限 2 超能力 9 非法 / tier
END_VAR
VAR
    rLd              : REAL                      ;  // 接触弧长 m / arc length
    rQp              : REAL                      ;  // 应力状态系数 / Qp
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rSigmaMpa > 0.0) AND (rWidthMm > 0.0) AND (rRollR > 0.0)
          AND (rDraftM > 0.0) AND (rHmeanM > 0.0);
rForceMn := 0.0;
rTorqueMNm := 0.0;
rUtil := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rLd := SQRT(rRollR * rDraftM);
    rQp := 0.8 + 0.35 * rLd / rHmeanM;
    rForceMn := 1.15 * rSigmaMpa * (rWidthMm / 1000.0) * rLd * rQp;
    rTorqueMNm := 2.0 * rForceMn * rLd * 0.45;
    IF rFmaxKn > 0.0 THEN
        rUtil := rForceMn * 1000.0 / rFmaxKn;
    END_IF;
    IF rUtil > 1.0 THEN
        iTier := 2;
    ELSIF rUtil > 0.9 THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
