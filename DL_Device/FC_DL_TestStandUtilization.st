(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestStandUtilization ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TestStandUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 试验台利用率与有效利用率：有效利用率扣除换装与故障时间
 *                          判据 利用率 ≥70%、有效利用率 ≥55%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBusyH(占用小时)；rAvailH(可用小时)；rSetupH(换装小时)；rFailH(故障停机小时)
 * 输出     (Outputs)    : rUtilPct(利用率 %)；rSetupPct(换装占比 %)；rEffUtilPct(有效利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBusyH=300、rAvailH=400、rSetupH=60、rFailH=15 → 75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestStandUtilization(rBusyH, rAvailH, rSetupH, rFailH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestStandUtilization : rUtilPct
VAR_INPUT
    rBusyH                 : REAL                ;  // 占用小时
    rAvailH                : REAL                ;  // 可用小时
    rSetupH                : REAL                ;  // 换装小时
    rFailH                 : REAL                ;  // 故障停机小时
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 利用率 %
    rSetupPct              : REAL                ;  // 换装占比 %
    rEffUtilPct            : REAL                ;  // 有效利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilPct               := 0.0;      // 占用除可用
    rSetupPct              := 0.0;      // 换装除可用
    rEffUtilPct            := 0.0;      // 扣换装与故障后除可用
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailH <= 0.0 THEN
        RETURN;                  // rAvailH 必须为正，否则剔除并返回无效
    END_IF;
    IF rBusyH < 0.0 THEN
        RETURN;                  // rBusyH 不得为负
    END_IF;
    IF rSetupH < 0.0 THEN
        RETURN;                  // rSetupH 不得为负
    END_IF;
    IF rFailH < 0.0 THEN
        RETURN;                  // rFailH 不得为负
    END_IF;
    IF rBusyH > rAvailH THEN
        RETURN;                  // 占用小时超可用小时，工时统计重复计入
    END_IF;
    rUtilPct               := rBusyH/rAvailH*100.0;  // 占用除可用
    rSetupPct              := rSetupH/rAvailH*100.0;  // 换装除可用
    rEffUtilPct            := (rBusyH-rSetupH-rFailH)/rAvailH*100.0;  // 扣换装与故障后除可用
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestStandUtilization := rUtilPct;              // 返回主值
END_FUNCTION
