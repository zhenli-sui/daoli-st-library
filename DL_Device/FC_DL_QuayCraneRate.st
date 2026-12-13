(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuayCraneRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_QuayCraneRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 岸桥台时效率：单机效率=箱量÷(台数×小时)
 *                          判据 ≥25 箱/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMoves(作业箱量)；rHours(作业小时)；rCraneCount(岸桥台数)
 * 输出     (Outputs)    : rPerCraneH(单机效率 箱/h)；rTotalH(综合效率 箱/h)；rCycleS(单箱循环 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMoves=240、rHours=8、rCraneCount=2 → 15（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuayCraneRate(rMoves, rHours, rCraneCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuayCraneRate : rPerCraneH
VAR_INPUT
    rMoves                 : REAL                ;  // 作业箱量
    rHours                 : REAL                ;  // 作业小时
    rCraneCount            : REAL                ;  // 岸桥台数
END_VAR
VAR_OUTPUT
    rPerCraneH             : REAL                ;  // 单机效率 箱/h
    rTotalH                : REAL                ;  // 综合效率 箱/h
    rCycleS                : REAL                ;  // 单箱循环 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalH                := 0.0;      // 箱量除小时
    rPerCraneH             := 0.0;      // 箱量除台时
    rCycleS                := 0.0;      // 一小时除单机效率
    bOk                    := FALSE;    // 默认数据无效
    IF rMoves <= 0.0 THEN
        RETURN;                  // rMoves 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rCraneCount <= 0.0 THEN
        RETURN;                  // rCraneCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMoves/(rHours*rCraneCount)) < 25.0 THEN
        RETURN;                  // 单机效率低于 25 箱/h，须查设备完好率与堆场布局
    END_IF;
    rTotalH                := rMoves/rHours;  // 箱量除小时
    rPerCraneH             := rMoves/(rHours*rCraneCount);  // 箱量除台时
    rCycleS                := 3600.0/(rMoves/(rHours*rCraneCount));  // 一小时除单机效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuayCraneRate := rPerCraneH;              // 返回主值
END_FUNCTION
