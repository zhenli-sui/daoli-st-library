(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSparePartLifeIndex
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·预测性维护
 * 功能 (Function)       :
 *   备件寿命指数：把“运行小时 / 动作次数 / 环境温度”三种消耗折算成一条剩余寿命百分比。
 *   取三种消耗的最大值而不是加权和：寿命由最先耗尽的那一项决定，加权和会掩盖短板。
 *   温度项用 fTempAvg 与基准温度之差线性加速（每高于基准 10 °C，消耗 ×1.5）——
 *   这是 Arrhenius 在小温区内的线性近似，用于继电器/电容这类件足够，不做精确反应速率。
 *   剩余寿命 <10% 置 bReplace，供备件请购；不直接停机，避免误判打断生产。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；IEC 61508-1 表 A.1（诊断覆盖）、IEC 60300-3-3（寿命周期费用）、Arrhenius 温度加速模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 任一额定值为 0 返回 FALSE；消耗率按最大项计；寿命指数截断到 0..100
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRunH         : REAL                     ｜ 累计运行小时
// [IN  ] fRatedH       : REAL                     ｜ 额定寿命小时（>0）
// [IN  ] nCycles       : INT                      ｜ 累计动作次数
// [IN  ] nRatedCycles  : INT                      ｜ 额定动作次数（>0）
// [IN  ] fTempAvg      : REAL                     ｜ 平均环境温度 °C
// [IN  ] fTempRef      : REAL                     ｜ 基准温度 °C（典型 40）
// [OUT ] fLifePct      : REAL                     ｜ 剩余寿命 %（0..100）
// [OUT ] nDriver       : INT                      ｜ 主导耗损项 1=小时 2=次数 3=温度
// [OUT ] bReplace      : BOOL                     ｜ 剩余寿命低于 10%
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: c1=run/ratedH；c2=cycles/ratedCyc；c3=c1×max(1,1+0.05×(T−Tref))；used=max；life=100−used×100
// 调用示例 / usage:
//   bOk := FC_DL_DiagSparePartLifeIndex(fRunH := 18200.0, fRatedH := 20000.0, nCycles := 940000,
//            nRatedCycles := 1000000, fTempAvg := 52.0, fTempRef := 40.0,
//            fLifePct => fL, nDriver => nD, bReplace => bR, bOk => bV);
//   // 小时 91%、次数 94%、温度加速 94%×1.6=150% → 取 150% → 寿命 0%（应更早已换）
// 扫描周期 / scan:  每日一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSparePartLifeIndex : BOOL
VAR_INPUT
    fRunH          : REAL;
    fRatedH        : REAL;
    nCycles        : INT;
    nRatedCycles   : INT;
    fTempAvg       : REAL;
    fTempRef       : REAL;
END_VAR
VAR_OUTPUT
    fLifePct       : REAL;
    nDriver        : INT;
    bReplace       : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    c1             : REAL;
    c2             : REAL;
    c3             : REAL;
    cMax           : REAL;
    fAcc           : REAL;
END_VAR
bOk := FALSE; fLifePct := 0.0; nDriver := 0; bReplace := FALSE;
IF (fRatedH <= 0.0) OR (nRatedCycles < 1) OR (fRunH < 0.0) OR (nCycles < 0) THEN
    FC_DL_DiagSparePartLifeIndex := FALSE;
    RETURN;
END_IF;

// 段 1｜基础消耗率
c1 := fRunH / fRatedH;
c2 := INT_TO_REAL(nCycles) / INT_TO_REAL(nRatedCycles);

// 段 2｜温度加速：每高 10 °C 消耗 ×1.5，低于基准不减速（只加速不延寿）
fAcc := 1.0 + 0.05 * (fTempAvg - fTempRef);
IF fAcc < 1.0 THEN
    fAcc := 1.0;
END_IF;
c3 := c1 * fAcc;

// 段 3｜取最大项
cMax := c1; nDriver := 1;
IF c2 > cMax THEN
    cMax := c2; nDriver := 2;
END_IF;
IF c3 > cMax THEN
    cMax := c3; nDriver := 3;
END_IF;

fLifePct := 100.0 - cMax * 100.0;
IF fLifePct < 0.0 THEN
    fLifePct := 0.0;
END_IF;
IF fLifePct > 100.0 THEN
    fLifePct := 100.0;
END_IF;
bReplace := (fLifePct < 10.0);
bOk := TRUE;
FC_DL_DiagSparePartLifeIndex := bOk;
END_FUNCTION
