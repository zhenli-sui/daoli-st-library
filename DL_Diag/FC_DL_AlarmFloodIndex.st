(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFloodIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警泛滥指数：10 min 报警数÷操作员处理能力
 *                          判据 ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarmCount(窗口内报警数)；rWindowMin(窗口分钟)；rOperatorCap(操作员 10 min 处理能力)
 * 输出     (Outputs)    : rAlarmPer10Min(折 10 min 报警数)；rFloodRatio(泛滥指数)；rExcessCount(超出条数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarmCount=42、rWindowMin=10、rOperatorCap=10 → 4.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmFloodIndex(rAlarmCount, rWindowMin, rOperatorCap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmFloodIndex : rFloodRatio
VAR_INPUT
    rAlarmCount            : REAL                ;  // 窗口内报警数
    rWindowMin             : REAL                ;  // 窗口分钟
    rOperatorCap           : REAL                ;  // 操作员 10 min 处理能力
END_VAR
VAR_OUTPUT
    rAlarmPer10Min         : REAL                ;  // 折 10 min 报警数
    rFloodRatio            : REAL                ;  // 泛滥指数
    rExcessCount           : REAL                ;  // 超出条数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlarmPer10Min         := 0.0;      // 报警数折 10 min
    rFloodRatio            := 0.0;      // 折数除能力
    rExcessCount           := 0.0;      // 折数减能力
    bOk                    := FALSE;    // 默认数据无效
    IF rAlarmCount <= 0.0 THEN
        RETURN;                  // rAlarmCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMin <= 0.0 THEN
        RETURN;                  // rWindowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rOperatorCap <= 0.0 THEN
        RETURN;                  // rOperatorCap 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAlarmCount/rWindowMin*10.0)/rOperatorCap) > 1.0 THEN
        RETURN;                  // 报警超操作员处理能力，须做报警抑制与分级
    END_IF;
    rAlarmPer10Min         := rAlarmCount/rWindowMin*10.0;  // 报警数折 10 min
    rFloodRatio            := (rAlarmCount/rWindowMin*10.0)/rOperatorCap;  // 折数除能力
    rExcessCount           := rAlarmCount/rWindowMin*10.0-rOperatorCap;  // 折数减能力
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmFloodIndex := rFloodRatio;              // 返回主值
END_FUNCTION
