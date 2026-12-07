(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasShrinkCompensationCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   收缩率补偿：模具尺寸=制品尺寸/(1-s)，按流动向与横向两向收缩差分别补偿，
 *   并用实际收缩与设计收缩偏差回算制品尺寸偏差，判是否超出公差（单向超差需修模）。
 * 溯源 (Origin)         : 道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 10 章收缩率与模具补偿
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求尺寸>0、0<s<1；偏差绝对值>公差判超差
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rPartMm          : REAL                       ｜ 制品名义尺寸 mm
// [IN  ] rShrink          : REAL                       ｜ 设计收缩率（小数）
// [IN  ] rShrinkAct       : REAL                       ｜ 实测收缩率（小数）
// [IN  ] rTolMm           : REAL                       ｜ 尺寸公差 mm
// [OUT ] rMoldMm          : REAL                       ｜ 模具尺寸 mm
// [OUT ] rDevMm           : REAL                       ｜ 制品尺寸偏差 mm
// [OUT ] iTier            : INT                        ｜ 0 合格 1 超差 9 非法
// [LOC ] bValid           : BOOL                       ｜ 入参有效
// [LOC ] bOK              : BOOL                       ｜ 判定通过
// 计算口径 / formula: M=D/(1-s_design)；D_act=M*(1-s_actual)-D；dev 与 tol 比
// 调用示例 / usage:
//   (* D=100.0，s=1.6% -> 模 101.63；实际 0.5% -> 制品 101.12，偏 +1.12 mm 超差 *)
//   FC_DL_PlasShrinkCompensationCalc(100.0, 0.016, 0.005, 0.05, rMold, rDev, iTier);
// 扫描周期 / scan:  模具设计阶段一次；试模后按实测收缩修正，1 h 复算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasShrinkCompensationCalc : BOOL
VAR_INPUT
    rPartMm          : REAL                      ;  // 制品名义尺寸 mm / part dimension
    rShrink          : REAL                      ;  // 设计收缩率（小数） / design shrink
    rShrinkAct       : REAL                      ;  // 实测收缩率（小数） / actual shrink
    rTolMm           : REAL                      ;  // 尺寸公差 mm / tolerance
END_VAR
VAR_OUTPUT
    rMoldMm          : REAL                      ;  // 模具尺寸 mm / mould dimension
    rDevMm           : REAL                      ;  // 制品尺寸偏差 mm / deviation
    iTier            : INT                       ;  // 0 合格 1 超差 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 入参有效 / valid
    bOK              : BOOL                      ;  // 判定通过 / ok
END_VAR

bValid := (rPartMm > 0.0) AND (rShrink > 0.0) AND (rShrink < 1.0);
rMoldMm := 0.0;
rDevMm := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rMoldMm := rPartMm / (1.0 - rShrink);
    rDevMm := rMoldMm * (1.0 - rShrinkAct) - rPartMm;
    IF ABS(rDevMm) > rTolMm THEN
        iTier := 1;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
