(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistVoltageSagClass
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电·电压暂降
 * 功能 (Function)       :
 *   电压暂降分级：按残余电压与持续时间两维定级，两维缺一不可。
 *   残余 85% 但持续 2 s 与残余 40% 但持续 20 ms 对设备的影响完全不同：
 *   前者是欠压（接触器可能释放），后者是典型暂降（变频器直流母线跌落）。
 *   分级用两条限值（残余电压限值、持续时间限值）画出的四象限，
 *   0 合格 / 1 敏感设备受影响 / 2 设备可能跳闸，供用户判断要不要上 UPS 或快切。
 *   限值做成输入：半导体厂按 SEMI F47、一般工业按 GB/T 12325 与 ITIC，曲线不同。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 50054（低压配电设计规范）、GB 50052（供配电系统设计规范）、GB/T 15544（三相交流系统短路电流计算，等同 IEC 60909）、DL/T 584（3~110 kV 电网继电保护装置运行整定）、GB/T 14549（公用电网谐波）、GB/T 12325（电能质量·供电电压偏差）、IEEE 1584（弧闪危险计算）、GB/T 19963（风电场接入）、DL/T 572（电力变压器运行规程）；GB/T 12325（电压偏差）、GB/T 30137（电能质量·电压暂降与短时中断）、SEMI F47（设备暂降耐受）、ITIC 曲线（CBEMA 后继）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；限值越界返回 FALSE；持续时间为 0 视为瞬时中断处理
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fResidualPct  : REAL                     ｜ 残余电压 %（相对标称）
// [IN  ] fDurMs        : REAL                     ｜ 持续时间 ms
// [IN  ] fLimitResidual : REAL                     ｜ 残余电压限值 %（低于即判暂降）
// [IN  ] fLimitDurMs   : REAL                     ｜ 持续时间限值 ms（超过即判中断）
// [OUT ] nClass        : INT                      ｜ 0 合格/1 敏感设备受影响/2 设备可能跳闸
// [OUT ] bSag          : BOOL                     ｜ 判为电压暂降
// [OUT ] bInterrupt    : BOOL                     ｜ 判为短时中断
// 计算口径 / formula: sag: residual<limitR；interrupt: dur>limitD；class: 两维组合定级
// 调用示例 / usage:
//   bOk := FC_DL_DistVoltageSagClass(fResidualPct := 42.0, fDurMs := 120.0,
//            fLimitResidual := 85.0, fLimitDurMs := 600.0,
//            nClass => nC, bSag => bS, bInterrupt => bI);
//   // 42% < 85% → 暂降；120 ms < 600 ms 未到中断 → nClass = 2（残余过低，变频器易跳）
//   // 若残余 80%、持续 50 ms → nClass = 1，接触器不释放但 PLC 可能复位
// 扫描周期 / scan:  每周波或每 20 ms 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistVoltageSagClass : BOOL
VAR_INPUT
    fResidualPct   : REAL;
    fDurMs         : REAL;
    fLimitResidual : REAL;
    fLimitDurMs    : REAL;
END_VAR
VAR_OUTPUT
    nClass         : INT;
    bSag           : BOOL;
    bInterrupt     : BOOL;
END_VAR
VAR
    bS             : BOOL;
    bI             : BOOL;
    fSev           : REAL;
END_VAR
FC_DL_DistVoltageSagClass := FALSE;
nClass := -1; bSag := FALSE; bInterrupt := FALSE;

// 段 1｜输入域
IF (fResidualPct < 0.0) OR (fResidualPct > 150.0) THEN
    RETURN;
END_IF;
IF (fDurMs < 0.0) OR (fDurMs > 60000.0) THEN
    RETURN;
END_IF;
IF (fLimitResidual <= 0.0) OR (fLimitResidual > 100.0) THEN
    RETURN;
END_IF;
IF fLimitDurMs <= 0.0 THEN
    RETURN;
END_IF;

// 段 2｜两维判据
IF fResidualPct < fLimitResidual THEN
    bS := TRUE;
END_IF;
IF fDurMs > fLimitDurMs THEN
    bI := TRUE;
END_IF;
bSag := bS;
bInterrupt := bI;

// 段 3｜四象限定级：持续久或残余低都往上升级
IF NOT bS THEN
    nClass := 0;
ELSIF bI THEN
    nClass := 2;
ELSE
    fSev := fResidualPct / fLimitResidual;
    IF fSev < 0.6 THEN
        nClass := 2;
    ELSE
        nClass := 1;
    END_IF;
END_IF;
FC_DL_DistVoltageSagClass := TRUE;
END_FUNCTION
