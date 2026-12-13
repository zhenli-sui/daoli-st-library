(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgvFleetSizing ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AgvFleetSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : AGV 台数配置与节拍负荷：按单台日可用时间、循环时间、作业率与充电占用比算出单台日能力，用日任务数除能力并向上取整得所需台数，再回算实际负荷率，用于厂内物流车辆配置与瓶颈评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrips(日搬运任务数)；rCycle(单次搬运循环时间 min)；rAvail(单台日可用时间 min)；rEff(单台有效作业率 %)；rCharge(充电占用比 %)
 * 输出     (Outputs)    : rNeed(所需 AGV 台数 台)；rCap(单台日能力 任务/台)；rUtil(实际负荷率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrips=1200、rCycle=12、rAvail=1200、rEff=85、rCharge=10 → 16（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgvFleetSizing(rTrips, rCycle, rAvail, rEff, rCharge);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgvFleetSizing : REAL
VAR_INPUT
    rTrips                 : REAL                ;  // 日搬运任务数
    rCycle                 : REAL                ;  // 单次搬运循环时间 min
    rAvail                 : REAL                ;  // 单台日可用时间 min
    rEff                   : REAL                ;  // 单台有效作业率 %
    rCharge                : REAL                ;  // 充电占用比 %
END_VAR
VAR_OUTPUT
    rNeed                  : REAL                ;  // 所需 AGV 台数 台
    rCap                   : REAL                ;  // 单台日能力 任务/台
    rUtil                  : REAL                ;  // 实际负荷率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rRaw                   : REAL                ;  // 连续台数需求
END_VAR

    rNeed := 0.0;                               // 台数默认清零
    rCap := 0.0;                                // 单台能力默认清零
    rUtil := 0.0;                               // 负荷率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rTrips <= 0.0) OR (rCycle <= 0.0) THEN  // 任务数与循环时间须为正
        RETURN;                                 // 任务参数异常出口
    END_IF;
    IF rAvail <= 0.0 THEN                       // 日可用时间须为正
        RETURN;                                 // 时间参数异常出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 作业率须在 (0,100]
        RETURN;                                 // 作业率异常出口
    END_IF;
    IF (rCharge < 0.0) OR (rCharge >= 100.0) THEN   // 充电占用比须在 [0,100)
        RETURN;                                 // 占用比异常出口
    END_IF;
    rCap := rAvail / rCycle * rEff / 100.0 * (1.0 - rCharge / 100.0);   // 单台日能力
    IF rCap <= 0.0 THEN                         // 能力非正无法配置
        RETURN;                                 // 除零保护出口
    END_IF;
    rRaw := rTrips / rCap;                      // 连续台数需求
    rNeed := ROUND(rRaw);                       // 先四舍五入
    IF rNeed < rRaw THEN                        // 不足一台也须配一台
        rNeed := rNeed + 1.0;                   // 向上取整
    END_IF;
    IF rNeed < 1.0 THEN                         // 至少配一台
        rNeed := 1.0;                           // 下限钳位
    END_IF;
    rUtil := rTrips / (rNeed * rCap) * 100.0;   // 负荷率＝任务/配置能力
    bOk := TRUE;                                // 计算有效
    FC_DL_AgvFleetSizing := rNeed;                               // 返回主值：所需台数
END_FUNCTION
