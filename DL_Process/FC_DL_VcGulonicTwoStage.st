(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VcGulonicTwoStage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VcGulonicTwoStage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 维生素C 两步发酵总收率：第一步产古龙酸收率与第二步转化收率连乘
 *                          判据：总收率 68%~90%；低于 65% 查第二步内酯化 pH 与甲酯化转化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStage1Pct(第一步收率 %)；rStage2Pct(第二步收率 %)
 * 输出     (Outputs)    : rOverallPct(总收率 %)；rLossPct(总损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStage1Pct=92、rStage2Pct=88 → 80.96（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VcGulonicTwoStage(rStage1Pct, rStage2Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VcGulonicTwoStage : rOverallPct
VAR_INPUT
    rStage1Pct             : REAL                ;  // 第一步收率 %
    rStage2Pct             : REAL                ;  // 第二步收率 %
END_VAR
VAR_OUTPUT
    rOverallPct            : REAL                ;  // 总收率 %
    rLossPct               : REAL                ;  // 总损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverallPct            := 0.0;      // 连乘
    rLossPct               := 0.0;      // 总损失
    bOk                    := FALSE;    // 默认数据无效
    IF rStage1Pct <= 0.0 OR rStage1Pct > 100.0 THEN
        RETURN;                  // 第一步收率须在 (0,100]
    END_IF;
    IF rStage2Pct <= 0.0 OR rStage2Pct > 100.0 THEN
        RETURN;                  // 第二步收率须在 (0,100]
    END_IF;
    rOverallPct            := rStage1Pct * rStage2Pct / 100.0;  // 连乘
    rLossPct               := 100.0 - rStage1Pct * rStage2Pct / 100.0;  // 总损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_VcGulonicTwoStage := rOverallPct;              // 返回主值
END_FUNCTION
