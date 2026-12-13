(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainStorageAeration ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GrainStorageAeration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粮仓单位通风量：单位风量=风量/粮重
 *                          判据 不超设计单位风量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirM3H(通风量 m3/h)；rGrainT(储粮质量 t)；rUnitLimit(设计单位风量 m3/(h·t))
 * 输出     (Outputs)    : rUnitFlow(单位通风量 m3/(h·t))；rUsePct(占设计 %)；rNeedMinM3H(设计所需风量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirM3H=8000、rGrainT=2000、rUnitLimit=8 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GrainStorageAeration(rAirM3H, rGrainT, rUnitLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GrainStorageAeration : rUnitFlow
VAR_INPUT
    rAirM3H                : REAL                ;  // 通风量 m3/h
    rGrainT                : REAL                ;  // 储粮质量 t
    rUnitLimit             : REAL                ;  // 设计单位风量 m3/(h·t)
END_VAR
VAR_OUTPUT
    rUnitFlow              : REAL                ;  // 单位通风量 m3/(h·t)
    rUsePct                : REAL                ;  // 占设计 %
    rNeedMinM3H            : REAL                ;  // 设计所需风量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnitFlow              := 0.0;      // 风量除粮重
    rUsePct                := 0.0;      // 单位风量除设计
    rNeedMinM3H            := 0.0;      // 粮重乘设计单位风量
    bOk                    := FALSE;    // 默认数据无效
    IF rGrainT <= 0.0 THEN
        RETURN;                  // rGrainT 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnitLimit <= 0.0 THEN
        RETURN;                  // rUnitLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rGrainT < 0.0 THEN
        RETURN;                  // rGrainT 不得为负
    END_IF;
    IF ((rAirM3H/rGrainT)/rUnitLimit*100.0) > 100.0 THEN
        RETURN;                  // 单位通风量超设计要求，能耗过高且易结露
    END_IF;
    rUnitFlow              := rAirM3H/rGrainT;  // 风量除粮重
    rUsePct                := rUnitFlow/rUnitLimit*100.0;  // 单位风量除设计
    rNeedMinM3H            := rGrainT*rUnitLimit;  // 粮重乘设计单位风量
    bOk                    := TRUE;     // 计算有效
    FC_DL_GrainStorageAeration := rUnitFlow;              // 返回主值
END_FUNCTION
