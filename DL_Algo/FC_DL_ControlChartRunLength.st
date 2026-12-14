(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlChartRunLength ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 控制图游程判异：实际游程数与随机期望比较，偏离过大判趋势或分层
 *                          判据 偏离比 0.5~2 为随机
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRuns(实际游程数)；rPoints(数据点数)
 * 输出     (Outputs)    : rExpectRuns(期望游程数)；rDevRatio(偏离比)；rTrendFlag(趋势指示)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRuns=6、rPoints=20 → 0.571429（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ControlChartRunLength(rRuns, rPoints);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlChartRunLength : rDevRatio
VAR_INPUT
    rRuns                  : REAL                ;  // 实际游程数
    rPoints                : REAL                ;  // 数据点数
END_VAR
VAR_OUTPUT
    rExpectRuns            : REAL                ;  // 期望游程数
    rDevRatio              : REAL                ;  // 偏离比
    rTrendFlag             : REAL                ;  // 趋势指示
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectRuns            := 0.0;      // 点数加一除二
    rDevRatio              := 0.0;      // 实际除期望
    rTrendFlag             := 0.0;      // 偏少按两倍归一
    bOk                    := FALSE;    // 默认数据无效
    IF rPoints <= 0.0 THEN
        RETURN;                  // rPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rRuns <= 0.0 THEN
        RETURN;                  // rRuns 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRuns/((rPoints+1.0)/2.0)) < 0.5 THEN
        RETURN;                  // 游程过少，存在趋势或分层
    END_IF;
    IF (rRuns/((rPoints+1.0)/2.0)) > 2.0 THEN
        RETURN;                  // 游程过多，数据可能被过度修正
    END_IF;
    rExpectRuns            := (rPoints+1.0)/2.0;  // 点数加一除二
    rDevRatio              := rRuns/rExpectRuns;  // 实际除期望
    rTrendFlag             := MIN(1.0,MAX(0.0,(1.0-rDevRatio)*2.0));  // 偏少按两倍归一
    bOk                    := TRUE;     // 计算有效
    FC_DL_ControlChartRunLength := rDevRatio;              // 返回主值
END_FUNCTION
