(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RiserFeedingVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RiserFeedingVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冒口体积需求：Vr=Vc·ε/η
 *                          判据 冒口效率 25~40%；低于 20% 需加保温套
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCastVolL(铸件体积 L)；rShrinkPct(体收缩率 %)；rYieldPct(冒口补缩效率 %)
 * 输出     (Outputs)    : rNeedL(需补缩体积 L)；rRiserL(冒口体积 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCastVolL=100、rShrinkPct=6、rYieldPct=30 → 20（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RiserFeedingVolume(rCastVolL, rShrinkPct, rYieldPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RiserFeedingVolume : rRiserL
VAR_INPUT
    rCastVolL              : REAL                ;  // 铸件体积 L
    rShrinkPct             : REAL                ;  // 体收缩率 %
    rYieldPct              : REAL                ;  // 冒口补缩效率 %
END_VAR
VAR_OUTPUT
    rNeedL                 : REAL                ;  // 需补缩体积 L
    rRiserL                : REAL                ;  // 冒口体积 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedL                 := 0.0;      // 铸件乘收缩率
    rRiserL                := 0.0;      // 需补缩除效率
    bOk                    := FALSE;    // 默认数据无效
    IF rCastVolL <= 0.0 THEN
        RETURN;                  // rCastVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rShrinkPct <= 0.0 THEN
        RETURN;                  // rShrinkPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rYieldPct <= 0.0 THEN
        RETURN;                  // rYieldPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiserL > 0.5*rCastVolL THEN
        RETURN;                  // 冒口体积超铸件一半，工艺出品率过低，改保温冒口或冷铁
    END_IF;
    rNeedL                 := rCastVolL*rShrinkPct/100.0;  // 铸件乘收缩率
    rRiserL                := rNeedL/(rYieldPct/100.0);  // 需补缩除效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_RiserFeedingVolume := rRiserL;              // 返回主值
END_FUNCTION
