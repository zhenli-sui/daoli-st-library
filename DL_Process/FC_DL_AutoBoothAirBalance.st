(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoBoothAirBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·涂装喷漆室
 * 功能 (Function)       :
 *   喷漆室风平衡：送风/排风不平衡率与断面风速，两个判据缺一不可。
 *   不平衡率超 ±10% 时漆雾会外溢（正压）或把外界灰尘吸进（负压），
 *   而断面风速低于 0.3 m/s 时漆雾抽不走、落在车身上形成颗粒——
 *   两个指标经常一个合格一个不合格，所以分开输出。
 *   断面风速按送风量除以截面算，用送风而不是排风：送风是受控量，排风随滤棉阻力变化。
 *   不平衡率以送风为基准，这样 RTO 或排风机波动时读数方向稳定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；GB 6514（涂装作业安全规程）、GB 14443（涂装作业安全通风）、ISO 12944-4、喷漆室断面风速 0.3~0.6 m/s（GB 6514 第 6 章）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；送风量或尺寸非正返回 FALSE；不平衡率以送风为基准
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSupply_m3h   : REAL                     ｜ 送风量 m³/h
// [IN  ] fExhaust_m3h  : REAL                     ｜ 排风量 m³/h
// [IN  ] fWidth_m      : REAL                     ｜ 室体宽度 m
// [IN  ] fHeight_m     : REAL                     ｜ 室体高度 m
// [IN  ] fMinFace_ms   : REAL                     ｜ 断面风速下限 m/s（典型 0.3）
// [OUT ] fImbalancePct : REAL                     ｜ 不平衡率 %（正=正压）
// [OUT ] fFaceVel      : REAL                     ｜ 断面风速 m/s
// [OUT ] bBalanceOk    : BOOL                     ｜ 不平衡率在 ±10% 内
// [OUT ] bFaceOk       : BOOL                     ｜ 断面风速达标
// 计算口径 / formula: imb=(Qs−Qe)/Qs×100；v=Qs/(3600×W×H)
// 调用示例 / usage:
//   bOk := FC_DL_AutoBoothAirBalance(fSupply_m3h := 36000.0, fExhaust_m3h := 33000.0,
//            fWidth_m := 4.0, fHeight_m := 2.5, fMinFace_ms := 0.3,
//            fImbalancePct => fI, fFaceVel => fV, bBalanceOk => bB, bFaceOk => bF);
//   // 不平衡率 (36−33)/36 = +8.3% 在 ±10% 内；风速 36000/36000 = 1.0 m/s 达标
//   // 若排风掉到 30,000：+16.7% 正压外溢漆雾，风速仍 1.0 —— 只有风平衡能发现
// 扫描周期 / scan:  每 1~5 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoBoothAirBalance : BOOL
VAR_INPUT
    fSupply_m3h    : REAL;
    fExhaust_m3h   : REAL;
    fWidth_m       : REAL;
    fHeight_m      : REAL;
    fMinFace_ms    : REAL;
END_VAR
VAR_OUTPUT
    fImbalancePct  : REAL;
    fFaceVel       : REAL;
    bBalanceOk     : BOOL;
    bFaceOk        : BOOL;
END_VAR
VAR
    fArea          : REAL;
END_VAR
FC_DL_AutoBoothAirBalance := FALSE;
fImbalancePct := 0.0; fFaceVel := 0.0; bBalanceOk := FALSE; bFaceOk := FALSE;

// 段 1｜输入域
IF (fSupply_m3h <= 0.0) OR (fExhaust_m3h <= 0.0) THEN
    RETURN;
END_IF;
IF (fWidth_m <= 0.0) OR (fHeight_m <= 0.0) THEN
    RETURN;
END_IF;

// 段 2｜不平衡率以送风为基准（送风是受控量）
fImbalancePct := (fSupply_m3h - fExhaust_m3h) / fSupply_m3h * 100.0;
IF fImbalancePct >= -10.0 AND fImbalancePct <= 10.0 THEN
    bBalanceOk := TRUE;
END_IF;

// 段 3｜断面风速按送风量算
fArea := fWidth_m * fHeight_m;
fFaceVel := fSupply_m3h / (3600.0 * fArea);
IF fFaceVel >= fMinFace_ms THEN
    bFaceOk := TRUE;
END_IF;
FC_DL_AutoBoothAirBalance := TRUE;
END_FUNCTION
