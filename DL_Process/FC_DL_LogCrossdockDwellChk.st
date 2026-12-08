(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogCrossdockDwellChk
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   越库（cross-dock）货物停留时长校验。
 *   越库要求「不落库、当天走」，停留超过计划窗口即失去越库意义（等于多一次搬运）。
 *   停留时长从卸车完成计到装车开始，超过窗口要给出升级提示。
 *   输出停留分钟数与是否超时，供月台调度决定是否转普通存储。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据越库作业（cross-docking）时效管理惯例：停留窗口通常 2~8 h
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 时间戳 0..2^31-1 s；窗口 30..1440 min
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] diUnloadDoneS      : DINT   ｜ 卸车完成时刻 秒
// [IN  ] diLoadStartS       : DINT   ｜ 装车开始时刻 秒
// [IN  ] nWindowMin         : INT    ｜ 计划停留窗口 min
// [OUT ] rDwellMin          : REAL   ｜ 实际停留 min
// [OUT ] rOverMin           : REAL   ｜ 超出 min
// [OUT ] bOverdue           : BOOL   ｜ 超时
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: dwell = (load - unload)/60；over = max(0, dwell - window)
// 调用示例 / usage:
//   bOk := FC_DL_LogCrossdockDwellChk(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogCrossdockDwellChk : BOOL
VAR_INPUT
    diUnloadDoneS  : DINT   ;  // 卸车完成时刻 秒
    diLoadStartS   : DINT   ;  // 装车开始时刻 秒
    nWindowMin     : INT    ;  // 计划停留窗口 min

END_VAR
VAR_OUTPUT
    rDwellMin      : REAL   ;  // 实际停留 min
    rOverMin       : REAL   ;  // 超出 min
    bOverdue       : BOOL   ;  // 超时
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    diDiffS        : DINT   ;  // 时差 秒
END_VAR
VAR CONSTANT
    DL_SEC_MIN           : REAL   := 60.0       ;  // 每分钟秒数
    DL_WIN_MIN           : INT    := 30         ;  // 窗口下限 min
    DL_WIN_MAX           : INT    := 1440       ;  // 窗口上限 min

END_VAR
    bOk := FALSE;
    rDwellMin := 0.0;
    rOverMin := 0.0;
    bOverdue := FALSE;

    IF (nWindowMin < DL_WIN_MIN) OR (nWindowMin > DL_WIN_MAX) THEN
        RETURN;
    END_IF;

    // 时差为负说明时间戳顺序错了（装车早于卸车），必须拒绝而不是取绝对值
    diDiffS := diLoadStartS - diUnloadDoneS;
    IF diDiffS < 0 THEN
        RETURN;
    END_IF;

    rDwellMin := DINT_TO_REAL(diDiffS) / DL_SEC_MIN;

    // 超时量按窗口计
    IF rDwellMin > INT_TO_REAL(nWindowMin) THEN
        rOverMin := rDwellMin - INT_TO_REAL(nWindowMin);
        bOverdue := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_LogCrossdockDwellChk := bOk;
END_FUNCTION
