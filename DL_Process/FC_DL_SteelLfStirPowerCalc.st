(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelLfStirPowerCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   LF 钢包底吹氩搅拌功率比功 eps (W/t)：由气体流量、熔池温度、钢水重量与熔池深度
 *   按 14.23*(Q*T/W)*ln(1+H/1.48) 计算；同时反算达到目标比功所需流量，判升温期/软吹窗口。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 6 章 LF 精炼搅拌功率经验式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 W/Q/T/H 均>0；比功窗口 [0.5, 8] kW/t，超 8 判卷渣风险
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rWeightT         : REAL                       ｜ 钢水重量 t
// [IN  ] rGasNl           : REAL                       ｜ 氩气流量 Nl/min
// [IN  ] rTempK           : REAL                       ｜ 钢水温度 K
// [IN  ] rDepthM          : REAL                       ｜ 熔池深度 m
// [IN  ] rEpsTarget       : REAL                       ｜ 目标比功 kW/t
// [OUT ] rEpsW            : REAL                       ｜ 比功 W/t
// [OUT ] rQReq            : REAL                       ｜ 目标比功所需流量 Nl/min
// [OUT ] rEpsKW           : REAL                       ｜ 比功 kW/t
// [OUT ] iTier            : INT                        ｜ 0 正常 1 偏弱 2 过强 9 非法
// [LOC ] rLn              : REAL                       ｜ ln(1+H/1.48)
// 计算口径 / formula: eps=14.23*(Q*T/W)*ln(1+H/1.48)；Q_req=eps_t*1000*W/(14.23*T*ln)
// 调用示例 / usage:
//   (* W=200 t，Q=100 Nl/min，T=1873 K，H=2.5 m -> eps=13.18 kW/t，偏强 *)
//   FC_DL_SteelLfStirPowerCalc(200.0, 100.0, 1873.0, 2.5, 2.0, rEps, rQreq, rEpsKW, iTier);
//   (* 目标 2.0 kW/t 时所需流量 15.2 Nl/min *)
// 扫描周期 / scan:  1 s 周期，流量变化后 3 s 生效（配管容积），本件不建模滞后
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelLfStirPowerCalc : BOOL
VAR_INPUT
    rWeightT         : REAL                      ;  // 钢水重量 t / steel weight
    rGasNl           : REAL                      ;  // 氩气流量 Nl/min / argon flow
    rTempK           : REAL                      ;  // 钢水温度 K / bath temperature
    rDepthM          : REAL                      ;  // 熔池深度 m / bath depth
    rEpsTarget       : REAL                      ;  // 目标比功 kW/t / target power
END_VAR
VAR_OUTPUT
    rEpsW            : REAL                      ;  // 比功 W/t / stirring power
    rQReq            : REAL                      ;  // 目标比功所需流量 Nl/min / required flow
    rEpsKW           : REAL                      ;  // 比功 kW/t / power per ton
    iTier            : INT                       ;  // 0 正常 1 偏弱 2 过强 9 非法 / tier
END_VAR
VAR
    rLn              : REAL                      ;  // ln(1+H/1.48) / depth term
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rWeightT > 0.0) AND (rGasNl > 0.0) AND (rTempK > 0.0) AND (rDepthM > 0.0);
rEpsW := 0.0;
rQReq := 0.0;
rEpsKW := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rLn := 1.0 + rDepthM / 1.48;
    IF rLn < 1.01 THEN
        rLn := 1.01;
    END_IF;
    rLn := LN(rLn);
    rEpsW := 14.23 * (rGasNl * rTempK / rWeightT) * rLn;
    rEpsKW := rEpsW / 1000.0;
    rQReq := rEpsTarget * 1000.0 * rWeightT / (14.23 * rTempK * rLn);
    IF rEpsKW < 0.5 THEN
        iTier := 1;
    ELSIF rEpsKW > 8.0 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
