(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelBofTurndownCarbonPred
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   吹炼终点碳预测：按一阶脱碳 -dC/dt=k*C，k 随供氧强度线性增强，
 *   由当前碳含量与剩余吹炼时间外推终点碳，并与目标碳比对给出继续吹/命中/过吹。
 * 溯源 (Origin)         : 道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 4 章脱碳动力学
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 rCMeas>0、rTRemain>=0、rIntensity>0；命中带宽 +-0.02%
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rCMeas           : REAL                       ｜ 当前熔池碳 %
// [IN  ] rTRemain         : REAL                       ｜ 剩余吹炼时间 min
// [IN  ] rIntensity       : REAL                       ｜ 供氧强度 Nm3/(t*min)
// [IN  ] rCTarget         : REAL                       ｜ 目标终点碳 %
// [OUT ] rCEnd            : REAL                       ｜ 预测终点碳 %
// [OUT ] rGap             : REAL                       ｜ 预测-目标偏差 %
// [OUT ] iTier            : INT                        ｜ 0 命中 1 需续吹 2 过吹 9 非法
// [LOC ] rK               : REAL                       ｜ 脱碳速率常数 1/min
// 计算口径 / formula: k=0.10+0.06*I；C_end=C0*exp(-k*t)；|C_end-Ctgt|<=0.02 命中
// 调用示例 / usage:
//   (* C0=0.60%，剩 3.0 min，强度 3.0 -> k=0.28/min，C_end=0.259% *)
//   FC_DL_SteelBofTurndownCarbonPred(0.60, 3.0, 3.0, 0.05, rCend, rGap, iTier);
// 扫描周期 / scan:  每 5~10 s 一次（随烟气分析刷新），只做外推不改写模型
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SteelBofTurndownCarbonPred : BOOL
VAR_INPUT
    rCMeas           : REAL                      ;  // 当前熔池碳 % / measured carbon
    rTRemain         : REAL                      ;  // 剩余吹炼时间 min / remaining time
    rIntensity       : REAL                      ;  // 供氧强度 Nm3/(t*min) / intensity
    rCTarget         : REAL                      ;  // 目标终点碳 % / target carbon
END_VAR
VAR_OUTPUT
    rCEnd            : REAL                      ;  // 预测终点碳 % / predicted end carbon
    rGap             : REAL                      ;  // 预测-目标偏差 % / gap
    iTier            : INT                       ;  // 0 命中 1 需续吹 2 过吹 9 非法 / tier
END_VAR
VAR
    rK               : REAL                      ;  // 脱碳速率常数 1/min / decarb rate
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rCMeas > 0.0) AND (rTRemain >= 0.0) AND (rIntensity > 0.0);
rCEnd := 0.0;
rGap := 0.0;
iTier := 9;
bOK := FALSE;
IF bValid THEN
    rK := 0.10 + 0.06 * rIntensity;
    IF rK > 0.60 THEN
        rK := 0.60;
    END_IF;
    rCEnd := rCMeas * EXP(-rK * rTRemain);
    rGap := rCEnd - rCTarget;
    IF rGap > 0.02 THEN
        iTier := 1;
    ELSIF rGap < -0.02 THEN
        iTier := 2;
    ELSE
        iTier := 0;
        bOK := TRUE;
    END_IF;
END_IF;

END_FUNCTION
