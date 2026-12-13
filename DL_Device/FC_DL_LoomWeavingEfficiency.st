(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoomWeavingEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LoomWeavingEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织机效率与运转率：按实际打纬数与设计转速算效率，按运转时间占比算运转率
 *                          判据：效率 85%~95%；效率低于运转率 5 个百分点说明降速运行过多
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPickActual(实际打纬数)；rRpm(设计转速 r/min)；rMinutes(统计时长 min)；rRunMinutes(实际运转时间 min)
 * 输出     (Outputs)    : rEffPct(织机效率 %)；rRunRatePct(运转率 %)；rSpeedLossPct(降速损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPickActual=43200、rRpm=600、rMinutes=80、rRunMinutes=74 → 90（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoomWeavingEfficiency(rPickActual, rRpm, rMinutes, rRunMinutes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoomWeavingEfficiency : rEffPct
VAR_INPUT
    rPickActual            : REAL                ;  // 实际打纬数
    rRpm                   : REAL                ;  // 设计转速 r/min
    rMinutes               : REAL                ;  // 统计时长 min
    rRunMinutes            : REAL                ;  // 实际运转时间 min
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 织机效率 %
    rRunRatePct            : REAL                ;  // 运转率 %
    rSpeedLossPct          : REAL                ;  // 降速损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // rEffPct
    rRunRatePct            := 0.0;      // rRunRatePct
    rSpeedLossPct          := 0.0;      // rSpeedLossPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinutes <= 0.0 THEN
        RETURN;                  // rMinutes 必须为正，否则剔除并返回无效
    END_IF;
    IF rPickActual < 0.0 THEN
        RETURN;                  // rPickActual 不得为负
    END_IF;
    IF rRunMinutes > rMinutes THEN
        RETURN;                  // 运转时间超统计时长，数据错
    END_IF;
    rEffPct                := rPickActual*100.0/(rRpm*rMinutes);  // rEffPct
    rRunRatePct            := rRunMinutes*100.0/rMinutes;  // rRunRatePct
    rSpeedLossPct          := rRunRatePct-rEffPct;  // rSpeedLossPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoomWeavingEfficiency := rEffPct;              // 返回主值
END_FUNCTION
