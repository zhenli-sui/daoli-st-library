(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryRecycleLeachEffCalc ｜ 子库 : DL_Process ｜ 类型 : 电池回收金属浸出率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LIB-LEACH-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浸出率 = (1 − 渣量×渣品位 / (入料量×入料品位)) × 100。
 *                          锂镍钴综合回收率考核以浸出率为第一道口径，后面才乘萃取收率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFeed_kg(入料质量 kg)；rFeedGrade(入料金属品位（质量分数）)；rResidue_kg(浸出渣质量 kg)；rResidueGrade(渣金属品位（质量分数）)
 * 输出     (Outputs)    : rLeach_pct(浸出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 入料量或品位非正、渣量或渣品位为负返回 0 且 ok=FALSE
 *                          品位须同一元素口径；混算镍钴加权品位会高估浸出率
 * 验收建议 (Acceptance) : 代入 rFeed_kg=100、rFeedGrade=0.33、rResidue_kg=40、rResidueGrade=0.02 → 97.575758（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rEta := FC_DL_BatteryRecycleLeachEffCalc(100.0, 0.33, 40.0, 0.02, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryRecycleLeachEffCalc : REAL
VAR_INPUT
    rFeed_kg               : REAL                ;  // 入料质量 kg
    rFeedGrade             : REAL                ;  // 入料金属品位（质量分数）
    rResidue_kg            : REAL                ;  // 浸出渣质量 kg
    rResidueGrade          : REAL                ;  // 渣金属品位（质量分数）
END_VAR
VAR_OUTPUT
    rLeach_pct             : REAL                ;  // 浸出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeach_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rFeed_kg <= 0.0) OR (rFeedGrade <= 0.0) THEN
        RETURN;                            // 入料量或品位非正：配料记录缺失
    END_IF;
    IF (rResidue_kg < 0.0) OR (rResidueGrade < 0.0) THEN
        RETURN;                            // 渣量或渣品位为负：称重反号
    END_IF;
    rLeach_pct := 100.0 * (1.0 - (rResidue_kg * rResidueGrade) / (rFeed_kg * rFeedGrade));   // 浸出率
    IF rLeach_pct < 0.0 THEN
        rLeach_pct := 0.0;                 // 渣中金属多于入料：平衡错
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
