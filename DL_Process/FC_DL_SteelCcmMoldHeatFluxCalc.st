(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelCcmMoldHeatFluxCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   连铸结晶器平均热流密度 q (kW/m2)：由冷却水量、进出水温差与铜板有效面积计算，
 *   按 0.8 / 2.0 MW/m2 双阈值判润滑不良（过低）与粘结漏钢风险（过高）。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 9 章结晶器传热
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求水量>0、周长>0、长度>0；负温差按 0 处理（传感器反接保护）
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rFlowLpm         : REAL                       ｜ 冷却水量 L/min
// [IN  ] rDeltaT          : REAL                       ｜ 进出水温差 K
// [IN  ] rPerimM          : REAL                       ｜ 结晶器周长 m
// [IN  ] rLenM            : REAL                       ｜ 有效长度 m
// [OUT ] rQkwm2           : REAL                       ｜ 热流密度 kW/m2
// [OUT ] rQmw             : REAL                       ｜ 热流密度 MW/m2
// [OUT ] iTier            : INT                        ｜ 0 正常 1 偏低 2 过高 9 非法
// [LOC ] rDT              : REAL                       ｜ 钳位后温差 K
// 计算口径 / formula: q=4.186*(F/60)*dT/A，A=周长*长度，单位 kW/m2
// 调用示例 / usage:
//   (* 4000 L/min，dT=6 K，1.6 m x 0.8 m -> q=1308 kW/m2=1.31 MW/m2，正常 *)
//   FC_DL_SteelCcmMoldHeatFluxCalc(4000.0, 6.0, 1.6, 0.8, rQ, rQmw, iTier);
// 扫描周期 / scan:  1 s 周期（水温差 5 s 均值），热流按 10 s 滑动均值判档
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelCcmMoldHeatFluxCalc : BOOL
VAR_INPUT
    rFlowLpm         : REAL                      ;  // 冷却水量 L/min / water flow
    rDeltaT          : REAL                      ;  // 进出水温差 K / delta T
    rPerimM          : REAL                      ;  // 结晶器周长 m / perimeter
    rLenM            : REAL                      ;  // 有效长度 m / effective length
END_VAR
VAR_OUTPUT
    rQkwm2           : REAL                      ;  // 热流密度 kW/m2 / heat flux
    rQmw             : REAL                      ;  // 热流密度 MW/m2 / heat flux MW
    iTier            : INT                       ;  // 0 正常 1 偏低 2 过高 9 非法 / tier
END_VAR
VAR
    rDT              : REAL                      ;  // 钳位后温差 K / clamped dT
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rFlowLpm > 0.0) AND (rPerimM > 0.0) AND (rLenM > 0.0);
rQkwm2 := 0.0;
rQmw := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rDT := rDeltaT;
    IF rDT < 0.0 THEN
        rDT := 0.0;
    END_IF;
    rQkwm2 := 4.186 * (rFlowLpm / 60.0) * rDT / (rPerimM * rLenM);
    rQmw := rQkwm2 / 1000.0;
    IF rQmw < 0.8 THEN
        iTier := 1;
    ELSIF rQmw > 2.0 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
