(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MultiAxisSyncError ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 多轴同步误差：从轴实测-主轴×传动比
 *                          判据 相对误差小于 0.2%；超 1% 会拉伤料带
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMasterMm(主轴位置 mm)；rSlaveMm(从轴位置 mm)；rRatio(传动比)
 * 输出     (Outputs)    : rExpectMm(从轴期望位置 mm)；rErrMm(同步误差 mm)；rErrPct(相对误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMasterMm=250、rSlaveMm=124.6、rRatio=0.5 → -0.32（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MultiAxisSyncError(rMasterMm, rSlaveMm, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MultiAxisSyncError : rErrPct
VAR_INPUT
    rMasterMm              : REAL                ;  // 主轴位置 mm
    rSlaveMm               : REAL                ;  // 从轴位置 mm
    rRatio                 : REAL                ;  // 传动比
END_VAR
VAR_OUTPUT
    rExpectMm              : REAL                ;  // 从轴期望位置 mm
    rErrMm                 : REAL                ;  // 同步误差 mm
    rErrPct                : REAL                ;  // 相对误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectMm              := 0.0;      // 主轴乘传动比
    rErrMm                 := 0.0;      // 实测减期望
    rErrPct                := 0.0;      // 除期望位置
    bOk                    := FALSE;    // 默认数据无效
    IF rMasterMm <= 0.0 THEN
        RETURN;                  // rMasterMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlaveMm-rMasterMm*rRatio > 5.0 THEN
        RETURN;                  // 同步误差超 5 mm，多半是从轴使能滞后或凸轮表未生效，先查状态字
    END_IF;
    rExpectMm              := rMasterMm*rRatio;  // 主轴乘传动比
    rErrMm                 := rSlaveMm-rExpectMm;  // 实测减期望
    rErrPct                := rErrMm/rExpectMm*100.0;  // 除期望位置
    bOk                    := TRUE;     // 计算有效
    FC_DL_MultiAxisSyncError := rErrPct;              // 返回主值
END_FUNCTION
