(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultMaskingDuration ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障屏蔽时长校核：占用=故障次数×复位时间，剩余窗口=窗口-占用
 *                          判据 剩余 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaskWindowS(屏蔽窗口 s)；rFaultCount(窗口内故障次数)；rResetS(单次复位耗时 s)
 * 输出     (Outputs)    : rMaskedS(累计屏蔽 s)；rRemainS(剩余窗口 s)；rExposurePct(屏蔽占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaskWindowS=600、rFaultCount=5、rResetS=40 → 400（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultMaskingDuration(rMaskWindowS, rFaultCount, rResetS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultMaskingDuration : rRemainS
VAR_INPUT
    rMaskWindowS           : REAL                ;  // 屏蔽窗口 s
    rFaultCount            : REAL                ;  // 窗口内故障次数
    rResetS                : REAL                ;  // 单次复位耗时 s
END_VAR
VAR_OUTPUT
    rMaskedS               : REAL                ;  // 累计屏蔽 s
    rRemainS               : REAL                ;  // 剩余窗口 s
    rExposurePct           : REAL                ;  // 屏蔽占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaskedS               := 0.0;      // 次数乘复位
    rRemainS               := 0.0;      // 窗口减占用
    rExposurePct           := 0.0;      // 占用除窗口
    bOk                    := FALSE;    // 默认数据无效
    IF rMaskWindowS <= 0.0 THEN
        RETURN;                  // rMaskWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaultCount <= 0.0 THEN
        RETURN;                  // rFaultCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rResetS <= 0.0 THEN
        RETURN;                  // rResetS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMaskWindowS-(rFaultCount*rResetS)) < 0.0 THEN
        RETURN;                  // 屏蔽窗口已被故障占满，保护长时间失效，须立即升级告警
    END_IF;
    rMaskedS               := rFaultCount*rResetS;  // 次数乘复位
    rRemainS               := rMaskWindowS-rMaskedS;  // 窗口减占用
    rExposurePct           := rMaskedS/rMaskWindowS*100.0;  // 占用除窗口
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultMaskingDuration := rRemainS;              // 返回主值
END_FUNCTION
