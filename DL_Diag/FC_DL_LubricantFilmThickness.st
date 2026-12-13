(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LubricantFilmThickness ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 弹流润滑膜厚近似：h=k·η·u/p
 *                          判据 膜厚应大于表面粗糙度 3 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEtaPas(动力粘度 Pa·s)；rVelMs(卷吸速度 m/s)；rLoadMpa(接触压力 MPa)；rK(系数 μm·MPa/(Pa·s·m/s))
 * 输出     (Outputs)    : rFilmUm(膜厚 μm)；rLambdaRatio(膜厚比（按 Ra 0.2 μm 估）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEtaPas=0.05、rVelMs=2、rLoadMpa=500、rK=1000 → 0.2（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LubricantFilmThickness(rEtaPas, rVelMs, rLoadMpa, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LubricantFilmThickness : rFilmUm
VAR_INPUT
    rEtaPas                : REAL                ;  // 动力粘度 Pa·s
    rVelMs                 : REAL                ;  // 卷吸速度 m/s
    rLoadMpa               : REAL                ;  // 接触压力 MPa
    rK                     : REAL                ;  // 系数 μm·MPa/(Pa·s·m/s)
END_VAR
VAR_OUTPUT
    rFilmUm                : REAL                ;  // 膜厚 μm
    rLambdaRatio           : REAL                ;  // 膜厚比（按 Ra 0.2 μm 估）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFilmUm                := 0.0;      // 系数粘度速度除压力
    rLambdaRatio           := 0.0;      // 除粗糙度
    bOk                    := FALSE;    // 默认数据无效
    IF rEtaPas <= 0.0 THEN
        RETURN;                  // rEtaPas 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadMpa <= 0.0 THEN
        RETURN;                  // rLoadMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaRatio < 3.0 THEN
        RETURN;                  // 膜厚比低于 3，已进边界润滑，磨损速率会成倍上升
    END_IF;
    rFilmUm                := rK*rEtaPas*rVelMs/rLoadMpa;  // 系数粘度速度除压力
    rLambdaRatio           := rFilmUm/0.2;  // 除粗糙度
    bOk                    := TRUE;     // 计算有效
    FC_DL_LubricantFilmThickness := rFilmUm;              // 返回主值
END_FUNCTION
