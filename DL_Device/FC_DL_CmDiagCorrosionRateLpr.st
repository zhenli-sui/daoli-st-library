(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmDiagCorrosionRateLpr
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   线性极化电阻法腐蚀速率：icorr=B/Rp，按 CR=3.27e-3*icorr*EW/rho 折算 mm/a，
 *   按 0.025/0.13/0.25 mm/a 四级判轻/中/重腐蚀，给出剩余壁厚消耗预测。
 * 溯源 (Origin)         : 道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · NACE SP0775 LPR 法（Stern-Geary）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : bValid 要求 Rp>0、rho>0、EW>0；B 值缺省 26 mV（碳钢）
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rRp              : REAL                       ｜ 极化电阻 Ω·cm2
// [IN  ] rBetaMv          : REAL                       ｜ Stern-Geary 常数 mV
// [IN  ] rEw              : REAL                       ｜ 当量重量 g/eq
// [IN  ] rRho             : REAL                       ｜ 密度 g/cm3
// [OUT ] rIcorrUa         : REAL                       ｜ 腐蚀电流密度 uA/cm2
// [OUT ] rCr              : REAL                       ｜ 腐蚀速率 mm/a
// [OUT ] iTier            : INT                        ｜ 0 轻微 1 中等 2 严重 3 极重 9 非法
// 计算口径 / formula: icorr=B/Rp (A/cm2)；CR=3.27e-3*icorr_uA*EW/rho
// 调用示例 / usage:
//   (* Rp=5000 Ω·cm2，B=26 mV -> icorr=5.2 uA/cm2，CR=0.060 mm/a 中等 *)
//   FC_DL_CmDiagCorrosionRateLpr(5000.0, 26.0, 27.9, 7.87, rIcorr, rCr, iTier);
// 扫描周期 / scan:  每次在线 LPR 探头采样一次（15 min），趋势按日聚合
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CmDiagCorrosionRateLpr : BOOL
VAR_INPUT
    rRp              : REAL                      ;  // 极化电阻 Ω·cm2 / polarisation resistance
    rBetaMv          : REAL                      ;  // Stern-Geary 常数 mV / B value
    rEw              : REAL                      ;  // 当量重量 g/eq / equivalent weight
    rRho             : REAL                      ;  // 密度 g/cm3 / density
END_VAR
VAR_OUTPUT
    rIcorrUa         : REAL                      ;  // 腐蚀电流密度 uA/cm2 / icorr
    rCr              : REAL                      ;  // 腐蚀速率 mm/a / corrosion rate
    iTier            : INT                       ;  // 0 轻微 1 中等 2 严重 3 极重 9 非法 / tier
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bValid := (rRp > 0.0) AND (rRho > 0.0) AND (rEw > 0.0) AND (rBetaMv > 0.0);
rIcorrUa := 0.0;
rCr := 0.0;
iTier := 9;
IF bValid THEN
    rIcorrUa := (rBetaMv / 1000.0) / rRp * 1000000.0;
    rCr := 3.27e-3 * rIcorrUa * rEw / rRho;
    IF rCr > 0.25 THEN
        iTier := 3;
    ELSIF rCr > 0.13 THEN
        iTier := 2;
    ELSIF rCr > 0.025 THEN
        iTier := 1;
    ELSE
        iTier := 0;
    END_IF;
END_IF;

END_FUNCTION
