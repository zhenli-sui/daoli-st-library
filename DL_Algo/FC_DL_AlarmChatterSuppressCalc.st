(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmChatterSuppressCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   抖动报警抑制参数计算。
 *   按过程量波动幅度、死区百分比与窗口内翻转次数算抖动指数，
 *   给出放宽后的死区与是否启用抑制，避免报警反复刷屏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 报警抖动（chattering）治理中的死区放宽与延时确认手段
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 量程 0.0001..100000；死区 0..20 %；翻转 0..10000 次
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rRange            : REAL ｜ 仪表量程跨度
// [IN] rDeadbandPct      : REAL ｜ 当前死区 %
// [IN] nTransitions      : INT ｜ 窗口内翻转次数
// [IN] nWindowMin        : INT ｜ 统计窗口 min
// [OUT] rChatterIndex     : REAL ｜ 抖动指数 次/h
// [OUT] rNewDeadbandPct   : REAL ｜ 建议死区 %
// [OUT] bSuppress         : BOOL ｜ 启用抑制
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: idx=trans/(win/60)；idx>30 抑制；newDb=db+idx/20，封顶 20 %
// 调用示例 / usage:
//   bOk := FC_DL_AlarmChatterSuppressCalc(100.0, 1.0, 40, 60, rIdx, rDb, bSup);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmChatterSuppressCalc : BOOL
VAR_INPUT
        rRange       : REAL ;  // 量程跨度
        rDeadbandPct : REAL ;  // 当前死区 %
        nTransitions : INT  ;  // 翻转次数
        nWindowMin   : INT  ;  // 窗口 min

END_VAR
VAR_OUTPUT
        rChatterIndex  : REAL ;  // 抖动指数 次/h
        rNewDeadbandPct: REAL ;  // 建议死区 %
        bSuppress      : BOOL ;  // 启用抑制
        bOk            : BOOL ;  // 参数合法

END_VAR
VAR
        rHours : REAL ;  // 窗口小时数
END_VAR
        rChatterIndex := 0.0;
        rNewDeadbandPct := 0.0;
        bSuppress := FALSE;
        bOk := FALSE;
        IF (rRange <= 0.0) OR (rDeadbandPct < 0.0) OR (rDeadbandPct > 20.0) THEN
            RETURN;
        END_IF;
        IF (nTransitions < 0) OR (nWindowMin <= 0) THEN
            RETURN;
        END_IF;
        rHours := INT_TO_REAL(nWindowMin) / 60.0;
        rChatterIndex := INT_TO_REAL(nTransitions) / rHours;
        (* 每小时翻转超过 30 次即判抖动，放宽死区 *)
        IF rChatterIndex > 30.0 THEN
            bSuppress := TRUE;
            rNewDeadbandPct := rDeadbandPct + rChatterIndex / 20.0;
            IF rNewDeadbandPct > 20.0 THEN
                rNewDeadbandPct := 20.0;
            END_IF;
        ELSE
            rNewDeadbandPct := rDeadbandPct;
        END_IF;
        bOk := TRUE;
        FC_DL_AlarmChatterSuppressCalc := bOk;
END_FUNCTION
