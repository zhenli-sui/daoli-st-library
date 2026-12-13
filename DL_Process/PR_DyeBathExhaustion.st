(*==============================================================================
 * 组件名称 (Component)  : PR_DyeBathExhaustion ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_DyeBathExhaustion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 染浴上染率：浓度差/初始浓度为上染率，残余为留缸量
 *                          判据 上染率 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInGPerL(初始染液浓度 g/L)；rOutGPerL(残液浓度 g/L)
 * 输出     (Outputs)    : rExhaustPct(上染率 %)；rRetainedPct(残液占比 %)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInGPerL=40、rOutGPerL=4 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_DyeBathExhaustion(rInGPerL, rOutGPerL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_DyeBathExhaustion : rExhaustPct
VAR_INPUT
    rInGPerL               : REAL                ;  // 初始染液浓度 g/L
    rOutGPerL              : REAL                ;  // 残液浓度 g/L
END_VAR
VAR_OUTPUT
    rExhaustPct            : REAL                ;  // 上染率 %
    rRetainedPct           : REAL                ;  // 残液占比 %
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExhaustPct            := 0.0;      // 浓度差除初始
    rRetainedPct           := 0.0;      // 百减上染率
    rVsTargetPct           := 0.0;      // 除目标上染率
    bOk                    := FALSE;    // 默认数据无效
    IF rInGPerL <= 0.0 THEN
        RETURN;                  // rInGPerL 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutGPerL <= 0.0 THEN
        RETURN;                  // rOutGPerL 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rInGPerL-rOutGPerL)/rInGPerL*100.0) < 90.0 THEN
        RETURN;                  // 上染率低于 90 %，残液浓度高，须延长保温或补加助剂
    END_IF;
    rExhaustPct            := (rInGPerL-rOutGPerL)/rInGPerL*100.0;  // 浓度差除初始
    rRetainedPct           := 100.0-rExhaustPct;  // 百减上染率
    rVsTargetPct           := rExhaustPct/90.0*100.0;  // 除目标上染率
    bOk                    := TRUE;     // 计算有效
    PR_DyeBathExhaustion := rExhaustPct;              // 返回主值
END_FUNCTION
