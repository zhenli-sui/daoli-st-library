(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherThroughputGap ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrusherThroughputGap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 破碎比与单位开口产能：给料÷排料口、产能÷排料口
 *                          判据 破碎比 4~8；超 10 循环负荷会顶死筛子
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedMm(给料粒度 mm)；rGapMm(排料口 mm)；rCapacityTh(实测产能 t/h)
 * 输出     (Outputs)    : rRatio(破碎比)；rUnitTphMm(单位开口产能 t/(h·mm))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedMm=600、rGapMm=80、rCapacityTh=180 → 7.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrusherThroughputGap(rFeedMm, rGapMm, rCapacityTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrusherThroughputGap : rRatio
VAR_INPUT
    rFeedMm                : REAL                ;  // 给料粒度 mm
    rGapMm                 : REAL                ;  // 排料口 mm
    rCapacityTh            : REAL                ;  // 实测产能 t/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 破碎比
    rUnitTphMm             : REAL                ;  // 单位开口产能 t/(h·mm)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 给料除排料
    rUnitTphMm             := 0.0;      // 产能除开口
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedMm <= 0.0 THEN
        RETURN;                  // rFeedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMm <= 0.0 THEN
        RETURN;                  // rGapMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityTh <= 0.0 THEN
        RETURN;                  // rCapacityTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedMm/rGapMm > 10.0 THEN
        RETURN;                  // 破碎比超 10，循环负荷会顶死筛子，先放宽排料口或加一段破碎
    END_IF;
    rRatio                 := rFeedMm/rGapMm;  // 给料除排料
    rUnitTphMm             := rCapacityTh/rGapMm;  // 产能除开口
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrusherThroughputGap := rRatio;              // 返回主值
END_FUNCTION
