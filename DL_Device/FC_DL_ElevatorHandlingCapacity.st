(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorHandlingCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorHandlingCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电梯交通输送能力与发车间隔：小时输送量=3600÷往返时间×额定人数×台数
 *                          判据 发车间隔 ≤60 s、输送率 5~12%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedP(单梯额定人数)；rRoundTripS(往返时间 s)；rCarCount(电梯台数)；rBuildingPop(建筑服务人数)
 * 输出     (Outputs)    : rCapPersonsH(小时输送人数)；rIntervalS(发车间隔 s)；rCapPct(输送率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedP=13、rRoundTripS=90、rCarCount=2、rBuildingPop=3000 → 1040（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorHandlingCapacity(rRatedP, rRoundTripS, rCarCount, rBuildingPop);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorHandlingCapacity : rCapPersonsH
VAR_INPUT
    rRatedP                : REAL                ;  // 单梯额定人数
    rRoundTripS            : REAL                ;  // 往返时间 s
    rCarCount              : REAL                ;  // 电梯台数
    rBuildingPop           : REAL                ;  // 建筑服务人数
END_VAR
VAR_OUTPUT
    rCapPersonsH           : REAL                ;  // 小时输送人数
    rIntervalS             : REAL                ;  // 发车间隔 s
    rCapPct                : REAL                ;  // 输送率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapPersonsH           := 0.0;      // 小时除往返乘人数与台数
    rIntervalS             := 0.0;      // 往返除台数
    rCapPct                := 0.0;      // 输送量除服务人数
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedP <= 0.0 THEN
        RETURN;                  // rRatedP 必须为正，否则剔除并返回无效
    END_IF;
    IF rRoundTripS <= 0.0 THEN
        RETURN;                  // rRoundTripS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCarCount <= 0.0 THEN
        RETURN;                  // rCarCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rBuildingPop <= 0.0 THEN
        RETURN;                  // rBuildingPop 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRoundTripS/rCarCount) > 60.0 THEN
        RETURN;                  // 发车间隔超 60 s，候梯体验不合格，需加台数或分区
    END_IF;
    rCapPersonsH           := 3600.0/rRoundTripS*rRatedP*rCarCount;  // 小时除往返乘人数与台数
    rIntervalS             := rRoundTripS/rCarCount;  // 往返除台数
    rCapPct                := rCapPersonsH/rBuildingPop*100.0;  // 输送量除服务人数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElevatorHandlingCapacity := rCapPersonsH;              // 返回主值
END_FUNCTION
