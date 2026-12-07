(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistFeederLoadBalanceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（馈线负载均衡）
 * 功能 (Function)       :
 *   一个低压配电屏出 4 条馈线，负载均衡度与可转供量计算：
 *   最重馈线的负载率、四条的平均、偏离度，以及「把多少负载从最重挪到最轻」能拉平。
 *   这不是为了好看：最重那条先到限值，整屏的可用容量就被它锁死了，
 *   把 10% 的负载换到隔壁空着的馈线，整屏可带容量立刻上去。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50054 低压配电设计规范
 *                         （馈线与回路负载率）、GB/T 15543 电能质量·三相电压不平衡、
 *                         《工业与民用配电设计手册》第四版 负荷计算与分配章；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 四条馈线的额定与实测均按 kVA（或同单位），不能混用 A 与 kVA；
 *                         均衡度按「(max-min)/avg」定义，越小越均衡；
 *                         可转供量 = (max - avg)，只是建议量，实际还受下游负荷分布限制
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   avg = (S1+S2+S3+S4)/4
//   imb% = (max - min)/avg × 100
//   heaviest = max 对应的馈线号（1..4）；最大负载率 = max/rated × 100
//   shift = max - avg                        建议转供容量 [kVA]
//   判据：imb <= 15% 且 最大负载率 <= 80% → 均衡
// 调用示例 / usage:
//   bOk := FC_DL_DistFeederLoadBalanceCalc(aLoadKva := aS, rRatedKva := 400.0,
//           rAvgKva => rA, rImbPct => rI, nHeaviest => nH,
//           rMaxUtilPct => rU, rShiftKva => rSh, bBalanced => bOk);
// 扫描周期 / 5 s（负荷分配统计；分钟级也可，5 s 便于抓瞬时偏载）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistFeederLoadBalanceCalc : BOOL
VAR_INPUT
    aLoadKva  : ARRAY[0..3] OF REAL;  // 四条馈线实测负载 [kVA]
    rRatedKva : REAL;                 // 单条馈线额定 [kVA]
END_VAR
VAR_OUTPUT
    rAvgKva     : REAL;  // 平均负载 [kVA]
    rImbPct     : REAL;  // 不均衡度 [%]
    nHeaviest   : INT;   // 最重馈线号 1..4
    rMaxUtilPct : REAL;  // 最重馈线负载率 [%]
    rShiftKva   : REAL;  // 建议转供容量 [kVA]
    bBalanced   : BOOL;  // TRUE = 不均衡度与负载率均在允限内
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_IMB : REAL := 15.0;   // 不均衡度允限 [%]
    DL_UTL : REAL := 80.0;   // 负载率允限 [%]
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    i     : INT;
    rSum  : REAL;
    rMax  : REAL;
    rMin  : REAL;
    nIdx  : INT;
END_VAR

// 段 1｜预置
rAvgKva := 0.0;
rImbPct := 0.0;
nHeaviest := 0;
rMaxUtilPct := 0.0;
rShiftKva := 0.0;
bBalanced := FALSE;

// 段 2｜求和与极值（先取 0 号作基准，避免用 0 初始化导致最小值恒为 0）
rSum := 0.0;
rMax := aLoadKva[0];
rMin := aLoadKva[0];
nIdx := 0;
FOR i := 0 TO 3 DO
    rSum := rSum + aLoadKva[i];
    IF aLoadKva[i] > rMax THEN
        rMax := aLoadKva[i];
        nIdx := i;
    END_IF;
    IF aLoadKva[i] < rMin THEN
        rMin := aLoadKva[i];
    END_IF;
END_FOR;
rAvgKva := rSum / 4.0;
nHeaviest := nIdx + 1;

// 段 3｜不均衡度与负载率
IF rAvgKva > DL_EPS THEN
    rImbPct := (rMax - rMin) / rAvgKva * DL_100;
    rShiftKva := rMax - rAvgKva;
END_IF;
IF rRatedKva > DL_EPS THEN
    rMaxUtilPct := rMax / rRatedKva * DL_100;
END_IF;

// 段 4｜判据
bBalanced := (rImbPct <= DL_IMB) AND (rMaxUtilPct <= DL_UTL) AND (rMin >= 0.0);

FC_DL_DistFeederLoadBalanceCalc := bBalanced;
END_FUNCTION
