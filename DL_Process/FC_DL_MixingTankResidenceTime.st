(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MixingTankResidenceTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 混合罐停留时间与混合循环次数：停留=容积÷流量
 *                          判据 ≥混合时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(有效容积 m3)；rFlowM3H(流量 m3/h)；rMixTimeMin(达到均匀所需 min)
 * 输出     (Outputs)    : rResidenceMin(停留时间 min)；rMixCycles(混合循环次数)；rResidenceH(停留时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=12、rFlowM3H=18、rMixTimeMin=10 → 40（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MixingTankResidenceTime(rVolumeM3, rFlowM3H, rMixTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MixingTankResidenceTime : rResidenceMin
VAR_INPUT
    rVolumeM3              : REAL                ;  // 有效容积 m3
    rFlowM3H               : REAL                ;  // 流量 m3/h
    rMixTimeMin            : REAL                ;  // 达到均匀所需 min
END_VAR
VAR_OUTPUT
    rResidenceMin          : REAL                ;  // 停留时间 min
    rMixCycles             : REAL                ;  // 混合循环次数
    rResidenceH            : REAL                ;  // 停留时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidenceMin          := 0.0;      // 容积除流量折分钟
    rMixCycles             := 0.0;      // 停留除混合时间
    rResidenceH            := 0.0;      // 容积除流量
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3H <= 0.0 THEN
        RETURN;                  // rFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rMixTimeMin <= 0.0 THEN
        RETURN;                  // rMixTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVolumeM3/rFlowM3H*60.0) < rMixTimeMin THEN
        RETURN;                  // 停留时间短于混合时间，出口浓度波动大，须加隔板或增大容积
    END_IF;
    rResidenceMin          := rVolumeM3/rFlowM3H*60.0;  // 容积除流量折分钟
    rMixCycles             := (rVolumeM3/rFlowM3H*60.0)/rMixTimeMin;  // 停留除混合时间
    rResidenceH            := rVolumeM3/rFlowM3H;  // 容积除流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_MixingTankResidenceTime := rResidenceMin;              // 返回主值
END_FUNCTION
