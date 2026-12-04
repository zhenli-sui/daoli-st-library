(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioHarvestSigmaFlux
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（收获离心）
 * 功能 (Function)       :
 *   碟片离心机收获段通量核算：按 Stokes 沉降速度与等效沉降面积 Σ 估算理论处理量，
 *   并给出实际进料占理论通量的负荷率。
 *   ① Stokes 速度 vg = Δρ·d²·g/(18μ)，d 用**米**、μ 用 **Pa·s**：把 µm 或 cP 直接
 *      代入会让 vg 小 1e12 或大 1000 倍，通量核算彻底失真（这是本族最常见错）；
 *   ② 理论通量 Q_th = vg × Σ，量纲 m/s × m² = m³/s，再折 m³/h 与 L/h；
 *   ③ 负荷率 = Q_actual/Q_th：>100% 表示"切割粒径以上的细胞会被带出"，
 *      不等于"立刻失败"，但澄清度一定下降；本件如实给出百分比而不做通过/失败判定，
 *      因为可接受负荷取决于下游过滤器容忍度，属工艺决策而非公式结论。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生物分离工程》（化学工业
 *                         出版社）第 4 章离心分离的 Σ 理论，Stokes 沉降式按
 *                         Perry 化学工程手册第 18 篇层流区沉降复核
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : rDiaUm>0、rViscCP>0、rSigmaM2>0；rFlowLph ≥0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rDiaUm    : REAL ｜ 目标切割粒径 µm（如 5.0）
// [IN ] rDrhoKgM3 : REAL ｜ 细胞与液相密度差 kg/m³（CHO 约 30~60）
// [IN ] rViscCP   : REAL ｜ 液相黏度 cP（培养基 37℃ 约 0.8~1.2）
// [IN ] rSigmaM2  : REAL ｜ 等效沉降面积 Σ，m²（厂商给，或按碟片数/角度算）
// [IN ] rFlowLph  : REAL ｜ 实际进料流量 L/h
// [OUT] rVgMs     : REAL ｜ 沉降速度 m/s
// [OUT] rQthLph   : REAL ｜ 理论通量 L/h
// [OUT] rLoadPct  : REAL ｜ 负荷率 %（实际/理论×100）
// [OUT] bOverload : BOOL ｜ 负荷率 >100%
// [OUT] bBad      : BOOL ｜ 入参非法
// [RET] 有效      : BOOL（= NOT bBad）
// 计算口径 / formula: vg=Δρ*d²*g/(18*μ)；Qth=vg*Σ；load=Q/Qth*100
// 调用示例 / usage:
//   // d=5 µm、Δρ=50 kg/m³、μ=1.0 cP、Σ=1000 m²、Q=2000 L/h
//   bOk := FC_DL_PharmaBioHarvestSigmaFlux(rDiaUm := 5.0, rDrhoKgM3 := 50.0,
//            rViscCP := 1.0, rSigmaM2 := 1000.0, rFlowLph := 2000.0,
//            rVgMs => rV, rQthLph => rQ, rLoadPct => rL, bOverload => bO, bBad => rB);
//   // vg≈6.81e-7 m/s → Qth≈2.45 m³/h=2453 L/h → 负荷≈81.5%
// 扫描周期 / scan:  批次开始/流量调整时调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioHarvestSigmaFlux : BOOL
VAR_INPUT
    rDiaUm    : REAL;
    rDrhoKgM3 : REAL;
    rViscCP   : REAL;
    rSigmaM2  : REAL;
    rFlowLph  : REAL;
END_VAR
VAR_OUTPUT
    rVgMs     : REAL;
    rQthLph   : REAL;
    rLoadPct  : REAL;
    bOverload : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    rDm  : REAL;
    rMu  : REAL;   // Pa·s
    rQthM3s : REAL;
END_VAR
VAR CONSTANT
    DL_G      : REAL := 9.80665;   // m/s²
    DL_UM_TO_M: REAL := 0.000001;  // 1 µm = 1e-6 m
    DL_CP_TO_PAS: REAL := 0.001;   // 1 cP = 1e-3 Pa·s
END_VAR

FC_DL_PharmaBioHarvestSigmaFlux := FALSE;
rVgMs := 0.0; rQthLph := 0.0; rLoadPct := 0.0; bOverload := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rDiaUm <= 0.0) OR (rViscCP <= 0.0) OR (rSigmaM2 <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;
IF rFlowLph < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜单位归一：µm→m、cP→Pa·s（这两步是整条链的命门）
rDm := rDiaUm * DL_UM_TO_M;
rMu := rViscCP * DL_CP_TO_PAS;

// 段 3｜Stokes 沉降速度（层流区）
rVgMs := rDrhoKgM3 * rDm * rDm * DL_G / (18.0 * rMu);

// 段 4｜理论通量：m³/s → L/h
rQthM3s := rVgMs * rSigmaM2;
rQthLph := rQthM3s * 3600.0 * 1000.0;

// 段 5｜负荷率
IF rQthLph > 0.0 THEN
    rLoadPct := rFlowLph / rQthLph * 100.0;
ELSE
    rLoadPct := 0.0;
END_IF;
IF rLoadPct > 100.0 THEN
    bOverload := TRUE;
END_IF;

FC_DL_PharmaBioHarvestSigmaFlux := TRUE;
END_FUNCTION
