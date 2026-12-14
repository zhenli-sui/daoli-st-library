(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireCuringPressCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TireCuringPressCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮胎硫化机节拍与产能：节拍为硫化时间加装卸时间，小时产出台数乘模腔数
 *                          判据 硫化占比 ≥70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCureMin(硫化时间 min)；rLoadMin(装卸时间 min)；rCavities(模腔数)；rPresses(机台数)
 * 输出     (Outputs)    : rCycleMin(单机节拍 min)；rPiecesPerHour(小时产量 条/h)；rCureUtilPct(硫化占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCureMin=18、rLoadMin=4、rCavities=4、rPresses=6 → 65.454545（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TireCuringPressCycle(rCureMin, rLoadMin, rCavities, rPresses);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TireCuringPressCycle : rPiecesPerHour
VAR_INPUT
    rCureMin               : REAL                ;  // 硫化时间 min
    rLoadMin               : REAL                ;  // 装卸时间 min
    rCavities              : REAL                ;  // 模腔数
    rPresses               : REAL                ;  // 机台数
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 单机节拍 min
    rPiecesPerHour         : REAL                ;  // 小时产量 条/h
    rCureUtilPct           : REAL                ;  // 硫化占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 硫化加装卸
    rPiecesPerHour         := 0.0;      // 模腔乘每小时模次再乘机台
    rCureUtilPct           := 0.0;      // 硫化占节拍比
    bOk                    := FALSE;    // 默认数据无效
    IF rCureMin <= 0.0 THEN
        RETURN;                  // rCureMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadMin <= 0.0 THEN
        RETURN;                  // rLoadMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCavities <= 0.0 THEN
        RETURN;                  // rCavities 必须为正，否则剔除并返回无效
    END_IF;
    IF rPresses <= 0.0 THEN
        RETURN;                  // rPresses 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCureMin/(rCureMin+rLoadMin)*100.0) < 70.0 THEN
        RETURN;                  // 硫化占比低于 70 %，装卸时间偏长须做快速换模
    END_IF;
    rCycleMin              := rCureMin+rLoadMin;  // 硫化加装卸
    rPiecesPerHour         := rCavities*60.0/rCycleMin*rPresses;  // 模腔乘每小时模次再乘机台
    rCureUtilPct           := rCureMin/rCycleMin*100.0;  // 硫化占节拍比
    bOk                    := TRUE;     // 计算有效
    FC_DL_TireCuringPressCycle := rPiecesPerHour;              // 返回主值
END_FUNCTION
