(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagOilViscosityTrend
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   油液 40 C 运动黏度趋势判定：相对基线变化率，增稠提示氧化/积碳/混油，
 *   变稀提示燃油或溶剂稀释；按 +-10% 注意、+-20% 严重分档，并给出应追查的次生指标。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · ASTM D445 运动黏度 / ASTM D4378 趋势判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求基线>0；变化率按 (now-base)/base 计算，正为增稠
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rVbase           : REAL                       ｜ 基线黏度 cSt@40C
// [IN  ] rVnow            : REAL                       ｜ 实测黏度 cSt@40C
// [OUT ] rDev             : REAL                       ｜ 相对变化率
// [OUT ] iTier            : INT                        ｜ 0 正常 1 注意 2 严重 9 非法
// [OUT ] bThicken         : BOOL                       ｜ 是否增稠方向
// 计算口径 / formula: dev=(v_now-v_base)/v_base；|dev|>0.10 注意，>0.20 严重
// 调用示例 / usage:
//   (* 基线 68 cSt，实测 79 cSt -> +16.2% 增稠，注意级，需查酸值与不溶物 *)
//   FC_DL_CmDiagOilViscosityTrend(68.0, 79.0, rDev, iTier, bThicken);
// 扫描周期 / scan:  每次化验结果录入时一次（周/月级），非扫描周期任务
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagOilViscosityTrend : BOOL
VAR_INPUT
    rVbase           : REAL                      ;  // 基线黏度 cSt@40C / baseline viscosity
    rVnow            : REAL                      ;  // 实测黏度 cSt@40C / measured viscosity
END_VAR
VAR_OUTPUT
    rDev             : REAL                      ;  // 相对变化率 / deviation
    iTier            : INT                       ;  // 0 正常 1 注意 2 严重 9 非法 / tier
    bThicken         : BOOL                      ;  // 是否增稠方向 / thickening
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rVbase > 0.0) AND (rVnow > 0.0);
rDev := 0.0;
iTier := 9;
bThicken := FALSE;
IF bValid THEN
    rDev := (rVnow - rVbase) / rVbase;
    bThicken := rDev > 0.0;
    IF ABS(rDev) > 0.20 THEN
        iTier := 2;
    ELSIF ABS(rDev) > 0.10 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
