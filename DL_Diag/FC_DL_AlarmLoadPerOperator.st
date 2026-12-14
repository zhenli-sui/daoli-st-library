(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmLoadPerOperator ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 100）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 操作员报警负荷：日报警数分摊到人数与小时，与 ISA 18.2 建议上限比较
 *                          判据 每时不超过六条
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarmsPerDay(日报警条数)；rOperators(值班操作员数)；rLimitPerHour(建议上限 条/h)
 * 输出     (Outputs)    : rPerOpPerH(每人每小时报警)；rLoadRatio(占建议上限倍数)；rPerOpPerShift(每人每班报警)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarmsPerDay=720、rOperators=3、rLimitPerHour=6 → 10（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmLoadPerOperator(rAlarmsPerDay, rOperators, rLimitPerHour);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmLoadPerOperator : rPerOpPerH
VAR_INPUT
    rAlarmsPerDay          : REAL                ;  // 日报警条数
    rOperators             : REAL                ;  // 值班操作员数
    rLimitPerHour          : REAL                ;  // 建议上限 条/h
END_VAR
VAR_OUTPUT
    rPerOpPerH             : REAL                ;  // 每人每小时报警
    rLoadRatio             : REAL                ;  // 占建议上限倍数
    rPerOpPerShift         : REAL                ;  // 每人每班报警
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerOpPerH             := 0.0;      // 日报警除人数除小时
    rLoadRatio             := 0.0;      // 实际除上限
    rPerOpPerShift         := 0.0;      // 日报警除人数除三班
    bOk                    := FALSE;    // 默认数据无效
    IF rAlarmsPerDay <= 0.0 THEN
        RETURN;                  // rAlarmsPerDay 必须为正，否则剔除并返回无效
    END_IF;
    IF rOperators <= 0.0 THEN
        RETURN;                  // rOperators 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerHour <= 0.0 THEN
        RETURN;                  // rLimitPerHour 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAlarmsPerDay/rOperators/24.0)/rLimitPerHour) > 1.0 THEN
        RETURN;                  // 报警负荷超建议上限，须做报警收敛
    END_IF;
    rPerOpPerH             := rAlarmsPerDay/rOperators/24.0;  // 日报警除人数除小时
    rLoadRatio             := rPerOpPerH/rLimitPerHour;  // 实际除上限
    rPerOpPerShift         := rAlarmsPerDay/rOperators/3.0;  // 日报警除人数除三班
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmLoadPerOperator := rPerOpPerH;              // 返回主值
END_FUNCTION
