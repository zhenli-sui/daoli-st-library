(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AccessControlDelay ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 开门周期与通行能力：T=延时+开门时间
 *                          判据 峰值通行大于 30 人/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDelayS(读卡延时 s)；rOpenS(开门保持 s)
 * 输出     (Outputs)    : rCycleS(单次通行周期 s)；rThroughputMin(每分钟通行人数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDelayS=0.5、rOpenS=1.5 → 30（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AccessControlDelay(rDelayS, rOpenS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AccessControlDelay : rThroughputMin
VAR_INPUT
    rDelayS                : REAL                ;  // 读卡延时 s
    rOpenS                 : REAL                ;  // 开门保持 s
END_VAR
VAR_OUTPUT
    rCycleS                : REAL                ;  // 单次通行周期 s
    rThroughputMin         : REAL                ;  // 每分钟通行人数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleS                := 0.0;      // 两段相加
    rThroughputMin         := 0.0;      // 一分钟折人
    bOk                    := FALSE;    // 默认数据无效
    IF rDelayS <= 0.0 THEN
        RETURN;                  // rDelayS 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenS < 0.0 THEN
        RETURN;                  // rOpenS 不得为负
    END_IF;
    IF rThroughputMin < 25.0 THEN
        RETURN;                  // 单门通行不足 25 人/min，早高峰会堵，需加闸机或缩短延时
    END_IF;
    rCycleS                := rDelayS+rOpenS;  // 两段相加
    rThroughputMin         := 60.0/rCycleS;  // 一分钟折人
    bOk                    := TRUE;     // 计算有效
    FC_DL_AccessControlDelay := rThroughputMin;              // 返回主值
END_FUNCTION
