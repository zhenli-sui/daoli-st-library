(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelBofOxygenIntensityCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   转炉供氧强度、吨钢氧耗与预测吹炼时间，按强度窗口 2.6~4.0 Nm3/(t*min) 分档
 *   判定弱搅拌（脱碳慢）/ 正常 / 喷溅风险（强度过高）。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 4 章供氧制度
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 纯计算；入参非法（吨位/流量/氧耗 <=0）时 bValid=FALSE，所有输出归零
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rTonnage         : REAL                       ｜ 钢水吨位 t
// [IN  ] rO2Total         : REAL                       ｜ 本炉总氧耗 Nm3
// [IN  ] rLanceRate       : REAL                       ｜ 氧枪流量 Nm3/min
// [OUT ] rIntensity       : REAL                       ｜ 供氧强度 Nm3/(t*min)
// [OUT ] rPerTon          : REAL                       ｜ 吨钢氧耗 Nm3/t
// [OUT ] rPredTime        : REAL                       ｜ 预测吹炼时间 min
// [OUT ] iTier            : INT                        ｜ 0 正常 1 偏弱 2 过强 9 非法
// 计算口径 / formula: 强度=Q_lance/W；吨钢氧耗=Q_total/W；吹炼时间=Q_total/Q_lance
// 调用示例 / usage:
//   IF FC_DL_SteelBofOxygenIntensityCalc(300.0, 15000.0, 900.0, rInt, rPerTon, rTime, iTier) THEN
//       (* 强度 3.00 Nm3/(t*min)，氧耗 50.0 Nm3/t，预测吹炼 16.67 min，iTier=0 正常 *)
//   END_IF
// 扫描周期 / scan:  事件触发（每炉次开吹前一次）或 1 s 周期刷新，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelBofOxygenIntensityCalc : BOOL
VAR_INPUT
    rTonnage         : REAL                      ;  // 钢水吨位 t / heat weight
    rO2Total         : REAL                      ;  // 本炉总氧耗 Nm3 / total oxygen
    rLanceRate       : REAL                      ;  // 氧枪流量 Nm3/min / lance flow
END_VAR
VAR_OUTPUT
    rIntensity       : REAL                      ;  // 供氧强度 Nm3/(t*min) / intensity
    rPerTon          : REAL                      ;  // 吨钢氧耗 Nm3/t / O2 per ton
    rPredTime        : REAL                      ;  // 预测吹炼时间 min / predicted blow time
    iTier            : INT                       ;  // 0 正常 1 偏弱 2 过强 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rTonnage > 0.0) AND (rO2Total > 0.0) AND (rLanceRate > 0.0);
rIntensity := 0.0;
rPerTon := 0.0;
rPredTime := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rIntensity := rLanceRate / rTonnage;
    rPerTon := rO2Total / rTonnage;
    rPredTime := rO2Total / rLanceRate;
    IF rIntensity < 2.6 THEN
        iTier := 1;
    ELSIF rIntensity > 4.0 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
