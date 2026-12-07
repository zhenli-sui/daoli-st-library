(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimTestRecordRing
 * 类型 (Type)           : FB（有状态，环形记录）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   仿真/测试过程记录环：每次提交（bCommit 上升沿）写入一条"步号 / 实测 / 期望 /
 *   判定"，最多保留 16 条，先进先出覆盖；可按"距今第 n 条"回读。
 *   ① 环满后覆盖最旧一条，但累计写入 nTotal 不清零、nOver 递增：把"被覆盖"当成
 *      "没发生"是记录环最常见的失真，事后复现时找不到断点；
 *   ② 回读按"距今年代"而不是绝对下标：下标随覆盖漂移，上位按下标取会错位；
 *   ③ 记录只留痕、不参与判定，判定结果由判定件给，避免"记录即结论"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2（报警管理）事件
 *                         记录环的先进先出与溢出计数约定，及 IEC 61131-3 数组
 *                         写指针回绕实现环的手法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/REAL
 * 接口约定 (Contract)   : nAge 从 0（最新）到 nStored-1（最旧）；容量固定 16
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bCommit  : BOOL  ｜ 上升沿写入一条记录
// [IN ] nStepNo  : INT   ｜ 步号（随记录保存）
// [IN ] rMeas    : REAL  ｜ 实测值
// [IN ] rExp     : REAL  ｜ 期望值
// [IN ] bPass    : BOOL  ｜ 该项判定
// [IN ] bRead    : BOOL  ｜ 置位时按 nAge 回读
// [IN ] nAge     : INT   ｜ 回读年代 0=最新
// [OUT] nStored  : INT   ｜ 当前已存条数（≤16）
// [OUT] nTotal   : DINT  ｜ 累计写入条数（含被覆盖）
// [OUT] nOver    : DINT  ｜ 被覆盖条数
// [OUT] rMeasOut : REAL  ｜ 回读实测
// [OUT] rExpOut  : REAL  ｜ 回读期望
// [OUT] rDevOut  : REAL  ｜ 回读偏差
// [OUT] nStepOut : INT   ｜ 回读步号
// [OUT] bPassOut : BOOL  ｜ 回读判定
// [OUT] bEmpty   : BOOL  ｜ 回读年代超出已存条数
// 计算口径 / formula: 写指针 nWr 自增回绕；回读下标 = (nWr-1-nAge+16) MOD 16
// 调用示例 / usage:
//   fbRec(bCommit := bLog, nStepNo := fbRunner.nCurStep, rMeas := rTank,
//         rExp := rSet, bPass := fbJudge.bPass, bRead := TRUE, nAge := 0);
//   // 最新一条：fbRec.rMeasOut / fbRec.bPassOut
// 扫描周期 / scan:  每周期调用；写入只在 bCommit 上升沿发生一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimTestRecordRing
VAR_INPUT
    bCommit : BOOL;
    nStepNo : INT;
    rMeas   : REAL;
    rExp    : REAL;
    bPass   : BOOL;
    bRead   : BOOL;
    nAge    : INT;
END_VAR
VAR_OUTPUT
    nStored  : INT;
    nTotal   : DINT;
    nOver    : DINT;
    rMeasOut : REAL;
    rExpOut  : REAL;
    rDevOut  : REAL;
    nStepOut : INT;
    bPassOut : BOOL;
    bEmpty   : BOOL;
END_VAR
VAR
    bCommitPrev : BOOL;
    nWr         : INT;    // 写指针 / write pointer
    nRd         : INT;    // 读指针 / read pointer
    i           : INT;
    anStep      : ARRAY[0..15] OF INT;
    arMeas      : ARRAY[0..15] OF REAL;
    arExp       : ARRAY[0..15] OF REAL;
    abPass      : ARRAY[0..15] OF BOOL;
END_VAR
VAR CONSTANT
    DL_RING_CAP : INT := 16;
END_VAR

// 段 1｜写入（上升沿）：写指针先落在空位，写完再回绕
IF bCommit AND NOT bCommitPrev THEN
    anStep[nWr] := nStepNo;
    arMeas[nWr] := rMeas;
    arExp[nWr] := rExp;
    abPass[nWr] := bPass;
    nTotal := nTotal + 1;
    IF nStored < DL_RING_CAP THEN
        nStored := nStored + 1;
    ELSE
        nOver := nOver + 1;      // 覆盖最旧：只计数不清零，留"丢过记录"的证据
    END_IF;
    nWr := nWr + 1;
    IF nWr >= DL_RING_CAP THEN
        nWr := 0;
    END_IF;
END_IF;
bCommitPrev := bCommit;

// 段 2｜回读（年代越界时置 bEmpty 并清输出，不返回上一次残值）
IF bRead THEN
    IF (nAge < 0) OR (nAge >= nStored) THEN
        bEmpty := TRUE;
        rMeasOut := 0.0; rExpOut := 0.0; rDevOut := 0.0;
        nStepOut := 0; bPassOut := FALSE;
    ELSE
        bEmpty := FALSE;
        nRd := nWr - 1 - nAge;
        WHILE nRd < 0 DO
            nRd := nRd + DL_RING_CAP;
        END_WHILE;
        rMeasOut := arMeas[nRd];
        rExpOut := arExp[nRd];
        rDevOut := arMeas[nRd] - arExp[nRd];
        nStepOut := anStep[nRd];
        bPassOut := abPass[nRd];
    END_IF;
END_IF;
END_FUNCTION_BLOCK
