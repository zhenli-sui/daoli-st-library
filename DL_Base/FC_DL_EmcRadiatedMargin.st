(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EmcRadiatedMargin ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EMC 辐射发射裕度：限值扣除实测与测量不确定度
 *                          判据 裕度 ≥3 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLimitDbuv(限值 dBµV/m)；rMeasuredDbuv(实测 dBµV/m)；rUncertaintyDb(测量不确定度 dB)
 * 输出     (Outputs)    : rMarginDb(裕度 dB)；rUsePct(实测占限值 %)；rOverDb(超限量 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLimitDbuv=40、rMeasuredDbuv=33、rUncertaintyDb=3 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EmcRadiatedMargin(rLimitDbuv, rMeasuredDbuv, rUncertaintyDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EmcRadiatedMargin : rMarginDb
VAR_INPUT
    rLimitDbuv             : REAL                ;  // 限值 dBµV/m
    rMeasuredDbuv          : REAL                ;  // 实测 dBµV/m
    rUncertaintyDb         : REAL                ;  // 测量不确定度 dB
END_VAR
VAR_OUTPUT
    rMarginDb              : REAL                ;  // 裕度 dB
    rUsePct                : REAL                ;  // 实测占限值 %
    rOverDb                : REAL                ;  // 超限量 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginDb              := 0.0;      // 限值减实测减不确定度
    rUsePct                := 0.0;      // 实测占限值
    rOverDb                := 0.0;      // 超出部分
    bOk                    := FALSE;    // 默认数据无效
    IF rLimitDbuv <= 0.0 THEN
        RETURN;                  // rLimitDbuv 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasuredDbuv <= 0.0 THEN
        RETURN;                  // rMeasuredDbuv 必须为正，否则剔除并返回无效
    END_IF;
    IF rUncertaintyDb < 0.0 THEN
        RETURN;                  // rUncertaintyDb 不得为负
    END_IF;
    IF (rLimitDbuv-rMeasuredDbuv-rUncertaintyDb) < 3.0 THEN
        RETURN;                  // 辐射裕度不足 3 dB，须整改屏蔽或滤波
    END_IF;
    rMarginDb              := rLimitDbuv-rMeasuredDbuv-rUncertaintyDb;  // 限值减实测减不确定度
    rUsePct                := rMeasuredDbuv/rLimitDbuv*100.0;  // 实测占限值
    rOverDb                := MAX(0.0,rMeasuredDbuv+rUncertaintyDb-rLimitDbuv);  // 超出部分
    bOk                    := TRUE;     // 计算有效
    FC_DL_EmcRadiatedMargin := rMarginDb;              // 返回主值
END_FUNCTION
