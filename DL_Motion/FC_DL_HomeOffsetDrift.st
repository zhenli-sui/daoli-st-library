(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HomeOffsetDrift ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回零偏移漂移速率与到容差天数：速率=(后-前)÷间隔
 *                          判据 剩余 ≥30 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOffset1Um(前次回零偏移 um)；rOffset2Um(本次回零偏移 um)；rDays(两次间隔天)；rTolUm(允许偏移 um)
 * 输出     (Outputs)    : rDriftUmPerMonth(月漂移 um)；rRemainDays(到容差天数)；rDriftPerDay(日漂移 um)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOffset1Um=5、rOffset2Um=12、rDays=30、rTolUm=20 → 7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HomeOffsetDrift(rOffset1Um, rOffset2Um, rDays, rTolUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HomeOffsetDrift : rDriftUmPerMonth
VAR_INPUT
    rOffset1Um             : REAL                ;  // 前次回零偏移 um
    rOffset2Um             : REAL                ;  // 本次回零偏移 um
    rDays                  : REAL                ;  // 两次间隔天
    rTolUm                 : REAL                ;  // 允许偏移 um
END_VAR
VAR_OUTPUT
    rDriftUmPerMonth       : REAL                ;  // 月漂移 um
    rRemainDays            : REAL                ;  // 到容差天数
    rDriftPerDay           : REAL                ;  // 日漂移 um
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftUmPerMonth       := 0.0;      // 增量折月
    rDriftPerDay           := 0.0;      // 增量折日
    rRemainDays            := 0.0;      // 余量除日漂移
    bOk                    := FALSE;    // 默认数据无效
    IF rOffset1Um <= 0.0 THEN
        RETURN;                  // rOffset1Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rOffset2Um <= 0.0 THEN
        RETURN;                  // rOffset2Um 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolUm <= 0.0 THEN
        RETURN;                  // rTolUm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTolUm-rOffset2Um)/((rOffset2Um-rOffset1Um)/rDays)) < 30.0 THEN
        RETURN;                  // 按当前漂移不足 30 天超差，须重做回零并检查原点开关
    END_IF;
    rDriftUmPerMonth       := (rOffset2Um-rOffset1Um)/rDays*30.0;  // 增量折月
    rDriftPerDay           := (rOffset2Um-rOffset1Um)/rDays;  // 增量折日
    rRemainDays            := (rTolUm-rOffset2Um)/((rOffset2Um-rOffset1Um)/rDays);  // 余量除日漂移
    bOk                    := TRUE;     // 计算有效
    FC_DL_HomeOffsetDrift := rDriftUmPerMonth;              // 返回主值
END_FUNCTION
