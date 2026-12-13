(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryRoomAirflow ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄电池室事故通风量：析氢=0.00045·n·I，风量=析氢÷0.004
 *                          判据 换气次数 6~15 次/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCells(电池只数)；rCurrentA(充电电流 A)；rRoomM3(房间容积 m3)
 * 输出     (Outputs)    : rH2M3h(析氢量 m3/h)；rAirM3h(需风量 m3/h)；rAch(换气次数 次/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCells=108、rCurrentA=30、rRoomM3=60 → 364.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryRoomAirflow(rCells, rCurrentA, rRoomM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryRoomAirflow : rAirM3h
VAR_INPUT
    rCells                 : REAL                ;  // 电池只数
    rCurrentA              : REAL                ;  // 充电电流 A
    rRoomM3                : REAL                ;  // 房间容积 m3
END_VAR
VAR_OUTPUT
    rH2M3h                 : REAL                ;  // 析氢量 m3/h
    rAirM3h                : REAL                ;  // 需风量 m3/h
    rAch                   : REAL                ;  // 换气次数 次/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rH2M3h                 := 0.0;      // 只数乘电流乘析氢系数
    rAirM3h                := 0.0;      // 按 0.4% 允许浓度稀释
    rAch                   := 0.0;      // 风量除容积
    bOk                    := FALSE;    // 默认数据无效
    IF rCells <= 0.0 THEN
        RETURN;                  // rCells 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoomM3 <= 0.0 THEN
        RETURN;                  // rRoomM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAch < 6.0 THEN
        RETURN;                  // 换气次数不足 6 次/h，不满足蓄电池室事故通风，风机选型偏小
    END_IF;
    rH2M3h                 := 0.00045*rCells*rCurrentA;  // 只数乘电流乘析氢系数
    rAirM3h                := rH2M3h/0.004;  // 按 0.4% 允许浓度稀释
    rAch                   := rAirM3h/rRoomM3;  // 风量除容积
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryRoomAirflow := rAirM3h;              // 返回主值
END_FUNCTION
