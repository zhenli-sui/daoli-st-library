(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLoopWireDrop
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·信号回路非理想性
 * 功能 (Function)       :
 *   模拟两线制 4~20 mA 回路的导线压降与供电不足导致的"电流塌陷"。
 *   物理链条：变送器需要最小端电压（典型 12 V，智能型 15~17 V）；
 *     回路可用电压 = 电源电压 − I × (导线电阻 + 采样电阻)；
 *     若可用电压 < 最小端电压，变送器无法维持恒流，输出电流**直接塌到 0**。
 *   为什么必须仿真：这是"信号偶尔掉到 0 但线路测通"的经典根因——
 *   12 V 供电、250 Ω 采样电阻在 20 mA 时已吃掉 5 V，再串 300 m 的 0.5 mm² 导线
 *   （约 2×23 Ω），可用电压只剩 12 − 5 − 0.92 ≈ 6 V，低于门槛，20 mA 时塌陷、
 *   4 mA 时正常——表现为"小信号正常、大信号丢失"，极易误判为仪表坏。
 *   本件输出压降构成与裕度，可直接用于回路改造（加粗线/降采样电阻/升压）核算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60381-1（4~20 mA 模拟信号）
 *                         与两线制变送器最小端电压规范（NAMUR NE 43 辅助）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；只算电量关系，不含动态滤波
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] fMa        : REAL ｜ 变送器理想输出电流 mA（3.6..21.0）
// [IN ] fSupplyV   : REAL ｜ 回路电源电压 V（12..30）
// [IN ] fWireOhm   : REAL ｜ 往返导线总电阻 Ω（0..500）
// [IN ] fShuntOhm  : REAL ｜ 采样电阻 Ω（通常 100/250）
// [IN ] fMinTxV    : REAL ｜ 变送器最小端电压 V（12..18）
// [OUT] fDropV     : REAL ｜ 回路总压降 V = I×(Rw+Rs)/1000
// [OUT] fTxV       : REAL ｜ 变送器端电压 V
// [OUT] fMaOut     : REAL ｜ 接收端实际电流 mA（塌陷时为 0）
// [OUT] fMarginV   : REAL ｜ 电压裕度 V（负=供电不足）
// [OUT] bCollapse  : BOOL｜ 已发生电流塌陷
// [OUT] bWarn      : BOOL｜ 裕度 < 1 V，接近塌陷边界
// 计算口径 / formula: fDropV = fMa/1000×(fWireOhm+fShuntOhm)；fTxV = fSupplyV − fDropV
// 调用示例 / usage:
//   fbL(bEnable := TRUE, fMa := 20.0, fSupplyV := 12.0, fWireOhm := 46.0,
//       fShuntOhm := 250.0, fMinTxV := 12.0, fDropV => fDv, fTxV => fTv,
//       fMaOut => fIo, fMarginV => fMv, bCollapse => bCl, bWarn => bWn);
//   // 20 mA×296 Ω = 5.92 V → 端电压 6.08 V < 12 V → 塌陷，fMaOut=0
// 扫描周期 / scan:  与任务同周期；有状态（无内部记忆，输出仅由当前输入决定）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLoopWireDrop
VAR_INPUT
    bEnable   : BOOL;
    fMa       : REAL;
    fSupplyV  : REAL;
    fWireOhm  : REAL;
    fShuntOhm : REAL;
    fMinTxV   : REAL;
END_VAR
VAR_OUTPUT
    fDropV    : REAL;
    fTxV      : REAL;
    fMaOut    : REAL;
    fMarginV  : REAL;
    bCollapse : BOOL;
    bWarn     : BOOL;
END_VAR
VAR
    fI     : REAL;
    fRtot  : REAL;
END_VAR

// 段 1｜直通
IF NOT bEnable THEN
    fMaOut := fMa;
    fDropV := 0.0;
    fTxV := fSupplyV;
    fMarginV := fSupplyV;
    bCollapse := FALSE;
    bWarn := FALSE;
    RETURN;
END_IF;

// 段 2｜输入钳位：电流不可能为负；电阻不可能为负（负值多为接线错位而非真负阻）
fI := fMa;
IF fI < 0.0 THEN
    fI := 0.0;
END_IF;
IF fI > 25.0 THEN
    fI := 25.0;
END_IF;
fRtot := fWireOhm + fShuntOhm;
IF fRtot < 0.0 THEN
    fRtot := 0.0;
END_IF;
IF fRtot > 2000.0 THEN
    fRtot := 2000.0;
END_IF;

// 段 3｜压降与端电压（mA → A 需除 1000，这是最常见的算错点）
fDropV := (fI / 1000.0) * fRtot;
fTxV := fSupplyV - fDropV;
fMarginV := fTxV - fMinTxV;

// 段 4｜塌陷判定：不是线性衰减，而是"低于门槛瞬间掉到 0"（恒流源失稳）
IF fMarginV <= 0.0 THEN
    bCollapse := TRUE;
    fMaOut := 0.0;
ELSIF fMarginV < 1.0 THEN
    bCollapse := FALSE;
    bWarn := TRUE;
    fMaOut := fI;                      // 边界区仍能工作，但需告警
ELSE
    bCollapse := FALSE;
    bWarn := FALSE;
    fMaOut := fI;
END_IF;
END_FUNCTION_BLOCK
