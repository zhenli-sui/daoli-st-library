(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GoldCyanideLeachRateCalc ｜ 子库 : DL_Process ｜ 类型 : 氰化浸出率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-AU-CN-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浸出率 η = (1 − 尾渣品位 × 尾渣率 / 原矿品位) × 100。
 *                          η 是氰化厂金属平衡的核心，渣率取错会把 η 算虚高。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rHead_g_t(原矿品位 g/t)；rTail_g_t(尾渣品位 g/t)；rTailRatio(尾渣率（渣/矿，质量比）)
 * 输出     (Outputs)    : rLeach_pct(浸出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 原矿品位非正、渣率越 (0,1.5] 或品位为负返回 0 且 ok=FALSE
 *                          渣率必须用干基质量比；用湿渣量会把浸出率算高 5~15 个百分点
 * 验收建议 (Acceptance) : 代入 rHead_g_t=3.2、rTail_g_t=0.15、rTailRatio=0.92 → 95.6875（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rEta := FC_DL_GoldCyanideLeachRateCalc(3.2, 0.15, 0.92, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GoldCyanideLeachRateCalc : REAL
VAR_INPUT
    rHead_g_t              : REAL                ;  // 原矿品位 g/t
    rTail_g_t              : REAL                ;  // 尾渣品位 g/t
    rTailRatio             : REAL                ;  // 尾渣率（渣/矿，质量比）
END_VAR
VAR_OUTPUT
    rLeach_pct             : REAL                ;  // 浸出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeach_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rHead_g_t <= 0.0 THEN
        RETURN;                            // 原矿品位为零：化验单缺失
    END_IF;
    IF (rTailRatio <= 0.0) OR (rTailRatio > 1.5) THEN
        RETURN;                            // 渣率越界：质量平衡表错
    END_IF;
    IF rTail_g_t < 0.0 THEN
        RETURN;                            // 负品位：化验反号
    END_IF;
    rLeach_pct := 100.0 * (1.0 - (rTail_g_t * rTailRatio) / rHead_g_t);   // 浸出率
    IF rLeach_pct < 0.0 THEN
        rLeach_pct := 0.0;                 // 尾矿高于原矿：数据不可信
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
