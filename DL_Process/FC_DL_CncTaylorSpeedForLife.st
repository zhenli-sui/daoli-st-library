(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CncTaylorSpeedForLife
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床·刀具寿命
 * 功能 (Function)       :
 *   泰勒刀具寿命方程反算：给定目标寿命 T，求允许切削速度 v。
 *     v·T^n = C  →  v = C / T^n
 *   指数 n 只接受三个工程常用档：0.125（高速钢）、0.25（硬质合金）、0.5（陶瓷/立方氮化硼）。
 *   为什么用 sqrt 链而不是通用幂函数：n 取上述三档时 T^n 恰好等于 T 的 2/4/8 次方根，
 *   用三次 Newton 迭代求平方根即可，避免 EXPT 在部分平台以 10 为底实现造成的偏差。
 *   v 低于 20 m/min 时置 bTooSlow：这不是“保守”，而是落在积屑瘤区，表面粗糙度反而变差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只给速度，不改程序；C 或 T 非正、n 非法时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fC            : REAL                     ｜ 寿命方程常数 C（m/min，50..2000）
// [IN  ] fLifeMin      : REAL                     ｜ 目标刀具寿命 min（1..600）
// [IN  ] nExpCode      : INT                      ｜ 指数档：1=0.125 2=0.25 3=0.5
// [OUT ] fSpeed        : REAL                     ｜ 允许切削速度 m/min
// [OUT ] fExpUsed      : REAL                     ｜ 实际使用的指数 n
// [OUT ] bTooSlow      : BOOL                     ｜ 速度低于 20 m/min
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: v = C / T^n；n∈{0.125,0.25,0.5}，T^n 用平方根链实现
// 调用示例 / usage:
//   bOk := FC_DL_CncTaylorSpeedForLife(fC := 300.0, fLifeMin := 15.0, nExpCode := 2,
//            fSpeed => fV, fExpUsed => fN, bTooSlow => bS, bOk => bV2);
//   // n=0.25 → T^0.25 = 15^0.25 = 1.968；v = 300/1.968 = 152.4 m/min
// 扫描周期 / scan:  刀具选型/寿命校核时调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CncTaylorSpeedForLife : BOOL
VAR_INPUT
    fC             : REAL;
    fLifeMin       : REAL;
    nExpCode       : INT;
END_VAR
VAR_OUTPUT
    fSpeed         : REAL;
    fExpUsed       : REAL;
    bTooSlow       : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fA             : REAL;
    fS2            : REAL;
    fT             : REAL;
    fP             : REAL;
    fX             : REAL;
    k              : INT;
END_VAR
bOk := FALSE; fSpeed := 0.0; fExpUsed := 0.0; bTooSlow := FALSE;
IF (fC < 50.0) OR (fC > 2000.0) OR (fLifeMin < 1.0) OR (fLifeMin > 600.0) THEN
    FC_DL_CncTaylorSpeedForLife := FALSE;
    RETURN;
END_IF;
IF (nExpCode < 1) OR (nExpCode > 3) THEN
    FC_DL_CncTaylorSpeedForLife := FALSE;
    RETURN;
END_IF;

fT := fLifeMin;

// 段 1｜Newton 求平方根：x ← (x + a/x)/2，初值取 (1+a)/2，10 次足够 1e-7
fA := fT;                                  // 待开方数
fX := (1.0 + fA) / 2.0;
FOR k := 1 TO 10 DO
    fX := 0.5 * (fX + fA / fX);
END_FOR;
fS2 := fX;                                 // T^0.5

// 段 2｜按档继续开方：每次把上一级结果当新被开方数，初值取上一级本身
fP := fS2;
IF nExpCode = 2 THEN
    fExpUsed := 0.25;
    fA := fS2;
    fX := fS2;
    FOR k := 1 TO 10 DO
        fX := 0.5 * (fX + fA / fX);
    END_FOR;
    fP := fX;                              // T^0.25
ELSIF nExpCode = 1 THEN
    fExpUsed := 0.125;
    fA := fS2;
    fX := fS2;
    FOR k := 1 TO 10 DO
        fX := 0.5 * (fX + fA / fX);
    END_FOR;
    fS2 := fX;                             // T^0.25
    fA := fS2;
    fX := fS2;
    FOR k := 1 TO 10 DO
        fX := 0.5 * (fX + fA / fX);
    END_FOR;
    fP := fX;                              // T^0.125
ELSE
    fExpUsed := 0.5;
END_IF;

IF fP <= 0.0 THEN
    FC_DL_CncTaylorSpeedForLife := FALSE;
    RETURN;
END_IF;

// 段 3｜反算速度
fSpeed := fC / fP;
bTooSlow := fSpeed < 20.0;
bOk := TRUE;
FC_DL_CncTaylorSpeedForLife := bOk;
END_FUNCTION
