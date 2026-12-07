(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimOrificeDpFlow
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   孔板/差压式流量计仿真：由差压反算质量流量与体积流量，含小信号切除与
 *   密度补偿入口。差压与流量是平方根关系，这一条决定了三件事：
 *   ① 量程比只有约 3:1（差压 1% 时流量才 10%）；② 低流量段 dq/dΔp 无穷大，
 *     噪声被放大，必须先切除再加开方；③ 反向流不能开方，只能判无效。
 *   本件把"切除—开方—密度补偿"顺序写死，不提供跳过切除的开关。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 5167-2:2022 第 5 章（孔板差压流量方程与流出系数）、
 *                         GB/T 2624.2 同条款；JJG 640 差压流量计检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 差压单位 kPa（内部×1000 转 Pa）；rKq 为已含 C/ε/A₂/√(1-β⁴) 的合并系数 [m²]，由标定给出
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rDp      差压 [kPa]，允许为负（判反向流）
//   rRho     工况密度 [kg/m³]，须 >0；温度压力变化大时应由上层做密度补偿后传入
//   rKq      合并流量系数 [m²]：Kq = C·ε·A₂/√(1-β⁴)，由孔板计算书或标定给出
//   rCutoff  小信号切除门限 [kPa]，典型取量程的 0.5%~1%
// 计算口径 / formula:
//   qm = 3600·Kq·√(2·ρ·Δp_Pa)   [kg/h]，Δp_Pa = Δp_kPa × 1000
//   qv = qm / ρ                  [m³/h]
//   Δp <= rCutoff 时输出 0 且 bBelowCutoff=TRUE（不输出开方后的噪声）
// 调用示例 / usage:
//   fbF(rDp := rDpKpa, rRho := 998.2, rKq := 3.2E-4, rCutoff := 0.05,
//       rMassFlow => rQm, rVolFlow => rQv, bValid => bOk, bReverse => bRev);
// 扫描周期 / 0.2~1 s（流量环典型 0.5 s）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimOrificeDpFlow
VAR_INPUT
    rDp     : REAL;
    rRho    : REAL;
    rKq     : REAL;
    rCutoff : REAL;
END_VAR
VAR_OUTPUT
    rMassFlow   : REAL;   // 质量流量 [kg/h]
    rVolFlow    : REAL;   // 体积流量 [m³/h]
    bValid      : BOOL;   // 参与控制有效
    bReverse    : BOOL;   // 差压为负（装反或倒流）
    bBelowCutoff: BOOL;   // 低于切除门限
    rDpPa       : REAL;   // 换算后的差压 [Pa]，便于核对量纲
END_VAR
VAR
    rDpAbs : REAL;
END_VAR

rMassFlow := 0.0;
rVolFlow := 0.0;
bValid := FALSE;
bReverse := FALSE;
bBelowCutoff := FALSE;
rDpPa := rDp * 1000.0;

IF (rRho <= 0.0) OR (rKq <= 0.0) THEN
    // 参数非法：不计算，避免负密度开方得到非法值
    rDpPa := 0.0;
ELSE
    IF rDp < 0.0 THEN
        // 段 1｜反向流：平方根无定义，只能判无效
        bReverse := TRUE;
    ELSE
        rDpAbs := rDp;
        IF rDpAbs <= rCutoff THEN
            // 段 2｜小信号切除：先切后开方，顺序不可颠倒
            bBelowCutoff := TRUE;
        ELSE
            // 段 3｜差压开方
            rMassFlow := 3600.0 * rKq * SQRT(2.0 * rRho * rDpAbs * 1000.0);
            rVolFlow := rMassFlow / rRho;
            bValid := TRUE;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
