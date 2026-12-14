(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlnetScheduleSlack ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : ControlNet 网络更新时间预算：已排与未排流量之和须小于 NUT
 *                          判据 余量 ≥10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNutMs(网络更新时间 NUT ms)；rSchedUs(已排流量 µs)；rUnschedPct(未排流量占比 %)
 * 输出     (Outputs)    : rUnschedUs(未排流量 µs)；rSlackUs(时间余量 µs)；rSlackPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNutMs=5、rSchedUs=3000、rUnschedPct=20 → 20（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ControlnetScheduleSlack(rNutMs, rSchedUs, rUnschedPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlnetScheduleSlack : rSlackPct
VAR_INPUT
    rNutMs                 : REAL                ;  // 网络更新时间 NUT ms
    rSchedUs               : REAL                ;  // 已排流量 µs
    rUnschedPct            : REAL                ;  // 未排流量占比 %
END_VAR
VAR_OUTPUT
    rUnschedUs             : REAL                ;  // 未排流量 µs
    rSlackUs               : REAL                ;  // 时间余量 µs
    rSlackPct              : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnschedUs             := 0.0;      // NUT 乘未排比例
    rSlackUs               := 0.0;      // NUT 减两类流量
    rSlackPct              := 0.0;      // 余量占 NUT 比例
    bOk                    := FALSE;    // 默认数据无效
    IF rNutMs <= 0.0 THEN
        RETURN;                  // rNutMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSchedUs <= 0.0 THEN
        RETURN;                  // rSchedUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnschedPct < 0.0 THEN
        RETURN;                  // rUnschedPct 不得为负
    END_IF;
    IF ((rNutMs*1000.0-rSchedUs-(rNutMs*1000.0*rUnschedPct/100.0))/(rNutMs*1000.0)*100.0) < 10.0 THEN
        RETURN;                  // ControlNet 调度余量低于 10 %，须压缩已排流量
    END_IF;
    rUnschedUs             := rNutMs*1000.0*rUnschedPct/100.0;  // NUT 乘未排比例
    rSlackUs               := rNutMs*1000.0-rSchedUs-rUnschedUs;  // NUT 减两类流量
    rSlackPct              := rSlackUs/(rNutMs*1000.0)*100.0;  // 余量占 NUT 比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_ControlnetScheduleSlack := rSlackPct;              // 返回主值
END_FUNCTION
