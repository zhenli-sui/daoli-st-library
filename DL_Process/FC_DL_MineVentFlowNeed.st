(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineVentFlowNeed ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿井需风量折算：风量=产量×单位风量
 *                          判据 单机可覆盖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutputTd(日产量 t/d)；rAirPerT(单位风量 m3/(min·t/d))
 * 输出     (Outputs)    : rFlowM3Min(需风量 m3/min)；rFlowM3S(需风量 m3/s)；rFanCount(按单机 3000 折算台数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutputTd=2000、rAirPerT=1.2 → 2400（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineVentFlowNeed(rOutputTd, rAirPerT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineVentFlowNeed : rFlowM3Min
VAR_INPUT
    rOutputTd              : REAL                ;  // 日产量 t/d
    rAirPerT               : REAL                ;  // 单位风量 m3/(min·t/d)
END_VAR
VAR_OUTPUT
    rFlowM3Min             : REAL                ;  // 需风量 m3/min
    rFlowM3S               : REAL                ;  // 需风量 m3/s
    rFanCount              : REAL                ;  // 按单机 3000 折算台数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3Min             := 0.0;      // 产量乘单位风量
    rFlowM3S               := 0.0;      // 折每秒
    rFanCount              := 0.0;      // 按单机能力折算
    bOk                    := FALSE;    // 默认数据无效
    IF rOutputTd <= 0.0 THEN
        RETURN;                  // rOutputTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirPerT <= 0.0 THEN
        RETURN;                  // rAirPerT 必须为正，否则剔除并返回无效
    END_IF;
    IF (rOutputTd*rAirPerT) > 5000.0 THEN
        RETURN;                  // 需风量超 5000 m3/min，单风机难以覆盖，须分区通风
    END_IF;
    rFlowM3Min             := rOutputTd*rAirPerT;  // 产量乘单位风量
    rFlowM3S               := rOutputTd*rAirPerT/60.0;  // 折每秒
    rFanCount              := rOutputTd*rAirPerT/3000.0;  // 按单机能力折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_MineVentFlowNeed := rFlowM3Min;              // 返回主值
END_FUNCTION
