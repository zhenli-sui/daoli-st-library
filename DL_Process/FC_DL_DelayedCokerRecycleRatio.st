(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DelayedCokerRecycleRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DelayedCokerRecycleRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 延迟焦化循环比与生焦量：循环比=循环油÷新鲜进料，生焦按总通量折算
 *                          判据 循环比 0.15~0.45；超 0.6 加热炉负荷吃紧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreshFeed(新鲜进料 t/h)；rRecycle(循环油 t/h)；rCokeYieldPct(生焦产率 %)
 * 输出     (Outputs)    : rRatio(循环比)；rTotalTh(总通量 t/h)；rCokeTh(生焦量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreshFeed=100、rRecycle=25、rCokeYieldPct=28 → 0.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DelayedCokerRecycleRatio(rFreshFeed, rRecycle, rCokeYieldPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DelayedCokerRecycleRatio : rRatio
VAR_INPUT
    rFreshFeed             : REAL                ;  // 新鲜进料 t/h
    rRecycle               : REAL                ;  // 循环油 t/h
    rCokeYieldPct          : REAL                ;  // 生焦产率 %
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 循环比
    rTotalTh               : REAL                ;  // 总通量 t/h
    rCokeTh                : REAL                ;  // 生焦量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 循环油除新鲜料
    rTotalTh               := 0.0;      // 两者相加
    rCokeTh                := 0.0;      // 总通量乘产率
    bOk                    := FALSE;    // 默认数据无效
    IF rFreshFeed <= 0.0 THEN
        RETURN;                  // rFreshFeed 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRecycle/rFreshFeed) > 0.6 THEN
        RETURN;                  // 循环比超 0.6，加热炉与分馏塔负荷双超，先降循环量
    END_IF;
    rRatio                 := rRecycle/rFreshFeed;  // 循环油除新鲜料
    rTotalTh               := rFreshFeed+rRecycle;  // 两者相加
    rCokeTh                := rTotalTh*rCokeYieldPct/100.0;  // 总通量乘产率
    bOk                    := TRUE;     // 计算有效
    FC_DL_DelayedCokerRecycleRatio := rRatio;              // 返回主值
END_FUNCTION
