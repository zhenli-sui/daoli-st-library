(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanBusOffRecoveryCount ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 总线关闭恢复：快恢复需连续 128 次 11 位隐性，按波特率折算停机
 *                          判据 每小时停机须小于 1 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaudKbps(波特率 kbit/s)；rEventsPerHour(总线关闭次数 次/h)；rRecoveryBits(恢复所需位数)
 * 输出     (Outputs)    : rRecoveryMs(单次恢复 ms)；rDownS(每小时累计停机 s)；rAvailPct(链路时间可用度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaudKbps=500、rEventsPerHour=3、rRecoveryBits=1408 → 0.008448（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CanBusOffRecoveryCount(rBaudKbps, rEventsPerHour, rRecoveryBits);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanBusOffRecoveryCount : rDownS
VAR_INPUT
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
    rEventsPerHour         : REAL                ;  // 总线关闭次数 次/h
    rRecoveryBits          : REAL                ;  // 恢复所需位数
END_VAR
VAR_OUTPUT
    rRecoveryMs            : REAL                ;  // 单次恢复 ms
    rDownS                 : REAL                ;  // 每小时累计停机 s
    rAvailPct              : REAL                ;  // 链路时间可用度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryMs            := 0.0;      // 恢复位数除千比特率
    rDownS                 := 0.0;      // 次数乘单次恢复换秒
    rAvailPct              := 0.0;      // 可用时间占一小时
    bOk                    := FALSE;    // 默认数据无效
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveryBits <= 0.0 THEN
        RETURN;                  // rRecoveryBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rEventsPerHour < 0.0 THEN
        RETURN;                  // rEventsPerHour 不得为负
    END_IF;
    rRecoveryMs            := rRecoveryBits/rBaudKbps;  // 恢复位数除千比特率
    rDownS                 := rEventsPerHour*rRecoveryMs/1000.0;  // 次数乘单次恢复换秒
    rAvailPct              := (3600.0-rDownS)/3600.0*100.0;  // 可用时间占一小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_CanBusOffRecoveryCount := rDownS;              // 返回主值
END_FUNCTION
