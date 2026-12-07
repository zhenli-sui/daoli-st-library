(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelCcmSecWaterRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   连铸二冷比水量 L/kg：由二冷水总量、拉速与铸坯断面算出质量流量后取比，
 *   按断面类型给 0.3~1.5 L/kg 窗口判偏冷（裂纹风险）/ 正常 / 偏热（鼓肚漏钢风险）。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 9 章二冷制度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求水量/拉速/断面>0；板坯窗口 0.30~0.90，方坯 0.80~1.50
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rWaterLpm        : REAL                       ｜ 二冷水总量 L/min
// [IN  ] rSpeedMpm        : REAL                       ｜ 拉速 m/min
// [IN  ] rThickMm         : REAL                       ｜ 铸坯厚度 mm
// [IN  ] rWidthMm         : REAL                       ｜ 铸坯宽度 mm
// [IN  ] iSection         : INT                        ｜ 1 板坯 2 方坯
// [OUT ] rRatio           : REAL                       ｜ 比水量 L/kg
// [OUT ] rMassFlow        : REAL                       ｜ 铸坯质量流量 kg/min
// [OUT ] iTier            : INT                        ｜ 0 正常 1 偏冷 2 偏热 9 非法
// [LOC ] rLo              : REAL                       ｜ 窗口下限 L/kg
// [LOC ] rHi              : REAL                       ｜ 窗口上限 L/kg
// 计算口径 / formula: m=v*t*w*7850/1e6 (kg/min)；ratio=Q_water/m
// 调用示例 / usage:
//   (* 1200 L/min，拉速 1.2 m/min，220x1200 mm -> 铸坯流量 2486 kg/min，比水 0.48 L/kg *)
//   FC_DL_SteelCcmSecWaterRatioCalc(1200.0, 1.2, 220.0, 1200.0, 1, rRatio, rM, iTier);
// 扫描周期 / scan:  2 s 周期；拉速取 20 s 均值，断面取当前浇次设定
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelCcmSecWaterRatioCalc : BOOL
VAR_INPUT
    rWaterLpm        : REAL                      ;  // 二冷水总量 L/min / secondary water
    rSpeedMpm        : REAL                      ;  // 拉速 m/min / casting speed
    rThickMm         : REAL                      ;  // 铸坯厚度 mm / thickness
    rWidthMm         : REAL                      ;  // 铸坯宽度 mm / width
    iSection         : INT                       ;  // 1 板坯 2 方坯 / section type
END_VAR
VAR_OUTPUT
    rRatio           : REAL                      ;  // 比水量 L/kg / specific water
    rMassFlow        : REAL                      ;  // 铸坯质量流量 kg/min / mass flow
    iTier            : INT                       ;  // 0 正常 1 偏冷 2 偏热 9 非法 / tier
END_VAR
VAR
    rLo              : REAL                      ;  // 窗口下限 L/kg / lower bound
    rHi              : REAL                      ;  // 窗口上限 L/kg / upper bound
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rWaterLpm > 0.0) AND (rSpeedMpm > 0.0) AND (rThickMm > 0.0) AND (rWidthMm > 0.0);
rRatio := 0.0;
rMassFlow := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rMassFlow := rSpeedMpm * (rThickMm * rWidthMm / 1000000.0) * 7850.0;
    rRatio := rWaterLpm / rMassFlow;
    rLo := 0.80;
    rHi := 1.50;
    IF iSection = 1 THEN
        rLo := 0.30;
        rHi := 0.90;
    END_IF;
    IF rRatio < rLo THEN
        iTier := 1;
    ELSIF rRatio > rHi THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
