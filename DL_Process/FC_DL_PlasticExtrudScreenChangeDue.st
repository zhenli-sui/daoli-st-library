(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudScreenChangeDue
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（换网时机）
 * 功能 (Function)       :
 *   换网到期三判据：压差上限、累计产量上限、连续运行时长上限，任一命中即到期，
 *   并输出原因码（1 压差 / 2 产量 / 4 时长，可叠加）。现场常见做法只盯压差，
 *   结果小产量高填充配方一直不换网，网前焦料进产品。
 * 溯源 (Origin)         : 道莅自研 · 依据 <挤出机换网器操作规程> 第 3 节换网周期 与 <塑料制品工艺卡> 换网字段
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 压差 MPa、产量 kg、时长 h；三项上限由工艺卡给定，0 或负表示该项不启用
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rDpMpa        当前压差 [MPa]
//   rDpLimitMpa   压差上限 [MPa]（<=0 不启用）
//   rMassKg       本次换网后累计产量 [kg]
//   rMassLimitKg  产量上限 [kg]（<=0 不启用）
//   rRunH         本次换网后连续运行时长 [h]
//   rRunLimitH    时长上限 [h]（<=0 不启用）
// 计算口径 / formula:
//   nReason = 1×(dp>=dp_limit) + 2×(mass>=mass_limit) + 4×(run>=run_limit)
//   到期 = nReason <> 0；熔体温度过高时工艺上应提前换网，由调用方下调上限
// 调用示例 / usage:
//   bDue := FC_DL_PlasticExtrudScreenChangeDue(rDpMpa := 16.2, rDpLimitMpa := 18.0,
//           rMassKg := 4200.0, rMassLimitKg := 8000.0, rRunH := 26.0,
//           rRunLimitH := 48.0, nReason => nReason, rMarginPct => rMargin);
// 扫描周期 / 按需（每 10 min 或每批次末）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudScreenChangeDue : BOOL
VAR_INPUT
    rDpMpa        : REAL;  // 当前压差 [MPa]
    rDpLimitMpa   : REAL;  // 压差上限 [MPa]
    rMassKg       : REAL;  // 累计产量 [kg]
    rMassLimitKg  : REAL;  // 产量上限 [kg]
    rRunH         : REAL;  // 连续运行 [h]
    rRunLimitH    : REAL;  // 时长上限 [h]
END_VAR
VAR_OUTPUT
    nReason       : INT;   // 原因码位组合
    rMarginPct    : REAL;  // 压差裕度 [%]（负=已超）
END_VAR
VAR CONSTANT
    DL_100  : REAL := 100.0;
    DL_ZERO : REAL := 0.0;
END_VAR
VAR
    nR : INT;
END_VAR

// 段 1｜预置
nR := 0;
rMarginPct := 0.0;

// 段 2｜三判据分别累计原因位
IF (rDpLimitMpa > DL_ZERO) AND (rDpMpa >= rDpLimitMpa) THEN
    nR := nR + 1;
END_IF;
IF (rMassLimitKg > DL_ZERO) AND (rMassKg >= rMassLimitKg) THEN
    nR := nR + 2;
END_IF;
IF (rRunLimitH > DL_ZERO) AND (rRunH >= rRunLimitH) THEN
    nR := nR + 4;
END_IF;
nReason := nR;

// 段 3｜压差裕度（供 HMI 显示趋势）
IF rDpLimitMpa > DL_ZERO THEN
    rMarginPct := (rDpLimitMpa - rDpMpa) / rDpLimitMpa * DL_100;
END_IF;

FC_DL_PlasticExtrudScreenChangeDue := (nR <> 0);
END_FUNCTION
