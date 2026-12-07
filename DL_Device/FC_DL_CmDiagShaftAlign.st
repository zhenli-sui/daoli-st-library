(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagShaftAlign
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   联轴器对中公差判定：以 1800 rpm 基准允许平行度/角度偏差按转速反比放宽，
 *   与实测偏差比对给出合格/超差与需修正方向；转速越高公差越严，低速不得放宽到无意义值。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · ANSI/ASA S2.75 对中公差（转速反比折算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 rpm 在 100~10000；放宽系数上限 6 倍（低于 300 rpm 截断）
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rRpm             : REAL                       ｜ 工作转速 rpm
// [IN  ] rParMm           : REAL                       ｜ 实测平行偏差 mm
// [IN  ] rAngMm           : REAL                       ｜ 实测角度偏差 mm/100mm
// [OUT ] rAllowP          : REAL                       ｜ 允许平行偏差 mm
// [OUT ] rAllowA          : REAL                       ｜ 允许角度偏差 mm/100mm
// [OUT ] rRatio           : REAL                       ｜ 超差倍数
// [OUT ] iTier            : INT                        ｜ 0 合格 1 超差 2 严重 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// [LOC ] rK               : REAL                       ｜ 公差放宽系数
// [LOC ] rRa              : REAL                       ｜ 角度超差倍数
// 计算口径 / formula: allow=base*(1800/rpm)，系数钳位 [1, 6]；超差比=max(par/allowP, ang/allowA)
// 调用示例 / usage:
//   (* 1200 rpm：平行允许 0.075 mm、角度 0.045 mm/100mm；实测 0.09 -> 超差 1.2 倍 *)
//   FC_DL_CmDiagShaftAlign(1200.0, 0.09, 0.03, rAp, rAa, rRatio, iTier);
// 扫描周期 / scan:  每次对中测量（检修/安装）一次；在线监测按 1 min
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagShaftAlign : BOOL
VAR_INPUT
    rRpm             : REAL                      ;  // 工作转速 rpm / speed
    rParMm           : REAL                      ;  // 实测平行偏差 mm / parallel offset
    rAngMm           : REAL                      ;  // 实测角度偏差 mm/100mm / angular offset
END_VAR
VAR_OUTPUT
    rAllowP          : REAL                      ;  // 允许平行偏差 mm / allow parallel
    rAllowA          : REAL                      ;  // 允许角度偏差 mm/100mm / allow angular
    rRatio           : REAL                      ;  // 超差倍数 / ratio
    iTier            : INT                       ;  // 0 合格 1 超差 2 严重 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
    rK               : REAL                      ;  // 公差放宽系数 / tolerance factor
    rRa              : REAL                      ;  // 角度超差倍数 / angular ratio
END_VAR

bValid := (rRpm >= 100.0) AND (rRpm <= 10000.0);
rAllowP := 0.0;
rAllowA := 0.0;
rRatio := 0.0;
iTier := 9;
IF bValid THEN
    rK := 1800.0 / rRpm;
    IF rK < 1.0 THEN
        rK := 1.0;
    ELSIF rK > 6.0 THEN
        rK := 6.0;
    END_IF;
    rAllowP := 0.05 * rK;
    rAllowA := 0.03 * rK;
    rRatio := rParMm / rAllowP;
    rRa := rAngMm / rAllowA;
    IF rRa > rRatio THEN
        rRatio := rRa;
    END_IF;
    IF rRatio > 1.5 THEN
        iTier := 2;
    ELSIF rRatio > 1.0 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
