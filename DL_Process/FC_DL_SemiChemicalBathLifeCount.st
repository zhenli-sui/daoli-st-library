(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiChemicalBathLifeCount
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·化学品管理
 * 功能 (Function)       :
 *   槽液寿命的双驱动判定：按累计片数给一个寿命，按化验浓度给另一个，取小者。
 *   为什么必须双驱动：只按片数会在低负荷期“用不完就换”（浪费），只在浓度报警才换会在
 *   高负荷期“浓度先崩”（报废整批）。两者取小是唯一不犯这两类错的规则。
 *   浓度口径用“占新液浓度的百分比”，不传绝对浓度——不同槽的绝对浓度差两个数量级，
 *   传绝对值等于把标定责任推给本件。
 *   低于 10 % 置 bChange；nDriver 指出是片数还是浓度先到限，决定换液后的工艺调整方向。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI C35、SEMI F57、半导体湿法制程化学品寿命管理实践（换液判据）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : nLimit>0 且 fConcPct 0..120；取两驱动的最小剩余百分比
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWaferAccum   : INT                      ｜ 本槽累计过片数
// [IN  ] nLimit        : INT                      ｜ 按片数换液上限（>0）
// [IN  ] fConcPct      : REAL                     ｜ 化验浓度占新液 %（0..120）
// [OUT ] fLifePct      : REAL                     ｜ 剩余寿命 %（0..100）
// [OUT ] nDriver       : INT                      ｜ 先到限的驱动 1=片数 2=浓度
// [OUT ] bChange       : BOOL                     ｜ 剩余低于 10 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: lifeCnt = (1−accum/limit)×100；lifeConc = conc%；life = min；driver=argmin
// 调用示例 / usage:
//   bOk := FC_DL_SemiChemicalBathLifeCount(nWaferAccum := 8500, nLimit := 10000, fConcPct := 42.0,
//            fLifePct => fL, nDriver => nD, bChange => bB, bOk => bV);
//   // 片数剩 15 %、浓度剩 42 % → 片数先到限，寿命 15 %，尚未到换液线
// 扫描周期 / scan:  每班化验一次并累计片数；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiChemicalBathLifeCount : BOOL
VAR_INPUT
    nWaferAccum    : INT;
    nLimit         : INT;
    fConcPct       : REAL;
END_VAR
VAR_OUTPUT
    fLifePct       : REAL;
    nDriver        : INT;
    bChange        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fCnt           : REAL;
END_VAR
bOk := FALSE; fLifePct := 0.0; nDriver := 0; bChange := FALSE;
IF (nWaferAccum < 0) OR (nLimit <= 0) OR (fConcPct < 0.0) OR (fConcPct > 120.0) THEN
    FC_DL_SemiChemicalBathLifeCount := FALSE;
    RETURN;
END_IF;

fCnt := (1.0 - INT_TO_REAL(nWaferAccum) / INT_TO_REAL(nLimit)) * 100.0;
IF fCnt < 0.0 THEN
    fCnt := 0.0;
END_IF;

IF fCnt <= fConcPct THEN
    fLifePct := fCnt;
    nDriver := 1;
ELSE
    fLifePct := fConcPct;
    nDriver := 2;
END_IF;

IF fLifePct > 100.0 THEN
    fLifePct := 100.0;
END_IF;
bChange := (fLifePct < 10.0);
bOk := TRUE;
FC_DL_SemiChemicalBathLifeCount := bOk;
END_FUNCTION
